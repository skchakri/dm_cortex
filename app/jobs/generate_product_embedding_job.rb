# frozen_string_literal: true

class GenerateProductEmbeddingJob < ApplicationJob
  queue_as :default

  # Generate embedding for a single product
  #
  # @param product_id [String] UUID of the product
  # @param client_id [String] UUID of the client (for multi-tenancy)
  def perform(product_id, client_id)
    client = Client.find(client_id)
    product = client.client_products.find(product_id)

    # Set current tenant for the service
    Current.client = client

    embeddings_service = Ai::EmbeddingsService.new(client: client)
    result = embeddings_service.generate_product_embedding(product)

    Rails.logger.info "Generated embedding for product #{product.sku}: #{result[:dimensions]} dimensions"
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "Product or client not found: #{e.message}"
    raise
  rescue StandardError => e
    Rails.logger.error "Failed to generate embedding for product #{product_id}: #{e.message}"
    raise
  ensure
    Current.client = nil
  end
end
