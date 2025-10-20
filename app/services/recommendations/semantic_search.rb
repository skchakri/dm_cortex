# frozen_string_literal: true

module Recommendations
  class SemanticSearch
    attr_reader :client, :user

    def initialize(client:, user: nil)
      @client = client
      @user = user
    end

    # Search for products using natural language query
    #
    # @param query [String] Natural language search query
    # @param limit [Integer] Number of results to return
    # @param filters [Hash] Optional filters (category, price_range, etc.)
    # @return [Array<Hash>] Matching products with relevance scores
    def search(query:, limit: 10, filters: {})
      # Generate embedding for the query
      embeddings_service = Ai::EmbeddingsService.new(client: client, user: user)
      query_embedding_result = embeddings_service.generate(text: query)
      query_embedding = query_embedding_result[:embedding]

      # Start with products that have embeddings
      products = client.client_products.where.not(embedding: nil)

      # Apply filters
      products = apply_filters(products, filters)

      # Perform vector similarity search
      similar_products = products
                           .order(Arel.sql("embedding <=> '#{query_embedding}'"))
                           .limit(limit)

      # Build results with relevance scores
      similar_products.map do |product|
        # Calculate distance (lower is better)
        distance = calculate_distance(query_embedding, product.embedding)

        # Convert distance to similarity score (0-1, higher is better)
        similarity_score = 1.0 / (1.0 + distance)

        {
          product_id: product.id,
          sku: product.sku,
          name: product.name,
          description: product.description,
          price: product.price.format,
          category: product.metadata["category"],
          relevance_score: similarity_score.round(3),
          reason: "Semantic match for: #{query.truncate(50)}",
          embedding_model: query_embedding_result[:model]
        }
      end
    end

    # Find products similar to a given product
    #
    # @param product [ClientProduct] The reference product
    # @param limit [Integer] Number of similar products to return
    # @return [Array<Hash>] Similar products with similarity scores
    def find_similar(product:, limit: 10)
      return [] unless product.embedding.present?

      similar_products = product.nearest_products(limit: limit)

      similar_products.map do |similar|
        {
          product_id: similar.id,
          sku: similar.sku,
          name: similar.name,
          description: similar.description,
          price: similar.price.format,
          category: similar.metadata["category"],
          similarity_score: (1.0 - similar.neighbor_distance).round(3),
          reason: "Similar to #{product.name}"
        }
      end
    end

    # Personalized search based on user's purchase history
    #
    # @param query [String] Natural language search query
    # @param limit [Integer] Number of results to return
    # @return [Array<Hash>] Personalized product recommendations
    def personalized_search(query:, limit: 10)
      raise "User required for personalized search" unless user

      # Get base semantic search results
      base_results = search(query: query, limit: limit * 2)

      # Boost results based on user preferences
      boosted_results = base_results.map do |result|
        boost_score = calculate_personalization_boost(result[:product_id])
        result[:relevance_score] = (result[:relevance_score] * (1.0 + boost_score)).round(3)
        result[:personalized] = boost_score > 0
        result
      end

      # Re-sort by boosted relevance and limit
      boosted_results.sort_by { |r| -r[:relevance_score] }.first(limit)
    end

    private

    def apply_filters(products, filters)
      # Filter by category
      if filters[:category]
        products = products.where("metadata->>'category' = ?", filters[:category])
      end

      # Filter by price range
      if filters[:min_price_cents]
        products = products.where("price_cents >= ?", filters[:min_price_cents])
      end

      if filters[:max_price_cents]
        products = products.where("price_cents <= ?", filters[:max_price_cents])
      end

      # Filter by tags
      if filters[:tags]
        products = products.where("metadata->'tags' ?| array[:tags]", tags: filters[:tags])
      end

      products
    end

    def calculate_distance(embedding1, embedding2)
      # Cosine distance calculation
      # Note: PostgreSQL pgvector handles this, but we can calculate manually if needed
      return 0.0 if embedding1 == embedding2

      # This is a simplified version; pgvector does this more efficiently
      dot_product = embedding1.zip(embedding2).map { |a, b| a * b }.sum
      magnitude1 = Math.sqrt(embedding1.map { |x| x**2 }.sum)
      magnitude2 = Math.sqrt(embedding2.map { |x| x**2 }.sum)

      1.0 - (dot_product / (magnitude1 * magnitude2))
    rescue StandardError
      0.5 # Default medium distance on error
    end

    def calculate_personalization_boost(product_id)
      return 0.0 unless user&.purchase_profile

      boost = 0.0

      # Boost if product is from user's favorite categories
      product = client.client_products.find(product_id)
      category = product.metadata["category"]

      if user.purchase_profile.favorite_categories&.include?(category)
        boost += 0.2
      end

      # Boost if user has purchased similar products
      if user.orders.joins(:order_items).where(order_items: { client_product_id: product_id }).exists?
        boost += 0.3
      end

      # Boost based on price affinity
      avg_order_value = user.purchase_profile.avg_order_value_cents
      if avg_order_value > 0
        price_ratio = product.price_cents.to_f / avg_order_value
        if price_ratio.between?(0.5, 1.5)
          boost += 0.1 # Price is in user's typical range
        end
      end

      boost
    end
  end
end
