# frozen_string_literal: true

class GenerateMissingEmbeddingsJob < ApplicationJob
  queue_as :low

  # Generate embeddings for all products that don't have them yet
  # This runs as a scheduled job (daily)
  def perform
    Client.find_each do |client|
      Current.client = client

      # Find products without embeddings
      products_without_embeddings = client.client_products
                                          .where(embedding: nil)
                                          .or(client.client_products.where(embedding_generated_at: nil))

      count = products_without_embeddings.count

      if count.zero?
        Rails.logger.info "Client #{client.name}: All products have embeddings"
        next
      end

      Rails.logger.info "Client #{client.name}: Generating embeddings for #{count} products"

      # Queue individual jobs for each product
      products_without_embeddings.find_each do |product|
        GenerateProductEmbeddingJob.perform_later(product.id, client.id)
      end

      Rails.logger.info "Client #{client.name}: Queued #{count} embedding generation jobs"
    ensure
      Current.client = nil
    end
  rescue StandardError => e
    Rails.logger.error "Failed to generate missing embeddings: #{e.message}"
    raise
  end
end
