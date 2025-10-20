# frozen_string_literal: true

module ClientPortal
  class ProductsController < BaseController
    before_action :set_product, only: [:show, :edit, :update, :destroy, :generate_embedding]

    def index
      @products = current_client.client_products.includes(:client_market).order(created_at: :desc)
      @products = @products.where(client_market_id: params[:market_id]) if params[:market_id].present?
      @products = @products.page(params[:page]).per(20)

      @total_products = current_client.client_products.count
      @products_with_embeddings = current_client.client_products.where.not(embedding: nil).count
      @products_without_embeddings = @total_products - @products_with_embeddings
    end

    def show
      @similar_products = @product.nearest_products(limit: 5) if @product.embedding.present?
    end

    def new
      @product = current_client.client_products.new
      @markets = current_client.client_markets
    end

    def create
      @product = current_client.client_products.new(product_params)

      if @product.save
        # Queue embedding generation in background
        GenerateProductEmbeddingJob.perform_later(@product.id, current_client.id)

        redirect_to client_portal_product_path(@product), notice: "Product created successfully. Embedding generation queued."
      else
        @markets = current_client.client_markets
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @markets = current_client.client_markets
    end

    def update
      if @product.update(product_params)
        # Regenerate embedding if description changed
        if @product.saved_change_to_description? || @product.saved_change_to_name?
          GenerateProductEmbeddingJob.perform_later(@product.id, current_client.id)
          flash[:notice] = "Product updated successfully. Embedding regeneration queued."
        else
          flash[:notice] = "Product updated successfully."
        end

        redirect_to client_portal_product_path(@product)
      else
        @markets = current_client.client_markets
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @product.destroy
      redirect_to client_portal_products_path, notice: "Product deleted successfully."
    end

    def generate_embedding
      GenerateProductEmbeddingJob.perform_later(@product.id, current_client.id)
      redirect_to client_portal_product_path(@product), notice: "Embedding generation queued."
    end

    def bulk_generate_embeddings
      products_without_embeddings = current_client.client_products
                                                  .where(embedding: nil)
                                                  .or(current_client.client_products.where(embedding_generated_at: nil))

      count = 0
      products_without_embeddings.find_each do |product|
        GenerateProductEmbeddingJob.perform_later(product.id, current_client.id)
        count += 1
      end

      redirect_to client_portal_products_path, notice: "Queued #{count} products for embedding generation."
    end

    def import
      @markets = current_client.client_markets
    end

    def import_csv
      unless params[:file].present?
        redirect_to import_client_portal_products_path, alert: "Please select a CSV file to upload"
        return
      end

      require 'csv'

      success_count = 0
      error_count = 0
      errors = []

      CSV.foreach(params[:file].path, headers: true, header_converters: :symbol) do |row|
        begin
          # Find or create market if market_name is provided
          market = nil
          if row[:market_name].present?
            market = current_client.client_markets.find_or_create_by!(name: row[:market_name])
          end

          product = current_client.client_products.create!(
            client_market: market,
            sku: row[:sku],
            name: row[:name],
            description: row[:description],
            price_cents: (row[:price]&.to_f * 100).to_i,
            price_currency: row[:currency] || 'USD',
            metadata: parse_metadata(row[:metadata])
          )

          # Queue embedding generation
          GenerateProductEmbeddingJob.perform_later(product.id, current_client.id)

          success_count += 1
        rescue => e
          error_count += 1
          errors << "Row #{row.to_h}: #{e.message}"
        end
      end

      if error_count > 0
        flash[:alert] = "Imported #{success_count} products with #{error_count} errors. Errors: #{errors.first(5).join('; ')}"
      else
        flash[:notice] = "Successfully imported #{success_count} products. Embeddings queued for generation."
      end

      redirect_to client_portal_products_path
    end

    private

    def set_product
      @product = current_client.client_products.find(params[:id])
    end

    def product_params
      params.require(:client_product).permit(
        :client_market_id,
        :sku,
        :name,
        :description,
        :price_cents,
        :price_currency,
        metadata: {}
      )
    end

    def parse_metadata(metadata_string)
      return {} unless metadata_string.present?

      begin
        JSON.parse(metadata_string)
      rescue JSON::ParserError
        {}
      end
    end
  end
end
