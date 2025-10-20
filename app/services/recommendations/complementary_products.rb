# frozen_string_literal: true

module Recommendations
  class ComplementaryProducts
    attr_reader :client

    def initialize(client:)
      @client = client
    end

    # Find products that complement a given product
    #
    # @param product [ClientProduct] The reference product
    # @param limit [Integer] Number of recommendations to return
    # @param strategies [Array<Symbol>] Recommendation strategies to use
    # @return [Array<Hash>] Complementary product recommendations
    def recommend(product:, limit: 10, strategies: [:embedding, :category, :collaborative])
      recommendations = []

      strategies.each do |strategy|
        case strategy
        when :embedding
          recommendations += embedding_based_recommendations(product, limit: limit)
        when :category
          recommendations += category_based_recommendations(product, limit: limit)
        when :collaborative
          recommendations += collaborative_filtering(product, limit: limit)
        end
      end

      # Remove duplicates and sort by confidence
      unique_recommendations = recommendations.uniq { |r| r[:product_id] }
      unique_recommendations.sort_by { |r| -r[:confidence] }.first(limit)
    end

    # Find products frequently bought together
    #
    # @param product [ClientProduct] The reference product
    # @param limit [Integer] Number of recommendations to return
    # @return [Array<Hash>] Products frequently bought together
    def frequently_bought_together(product:, limit: 5)
      # Find orders containing this product
      orders_with_product = Order
                              .joins(:order_items)
                              .where(client: client)
                              .where(order_items: { client_product_id: product.id })
                              .pluck(:id)

      return [] if orders_with_product.empty?

      # Find other products in those orders
      co_purchased_products = OrderItem
                                .joins(:order)
                                .where(orders: { id: orders_with_product })
                                .where.not(client_product_id: product.id)
                                .group(:client_product_id)
                                .count
                                .sort_by { |_product_id, count| -count }
                                .first(limit)

      # Build recommendations
      total_orders = orders_with_product.count.to_f

      co_purchased_products.map do |(product_id, count)|
        co_product = client.client_products.find(product_id)
        confidence = count / total_orders

        {
          product_id: co_product.id,
          sku: co_product.sku,
          name: co_product.name,
          price: co_product.price.format,
          confidence: confidence.round(2),
          reason: "Bought together #{count} time(s)",
          strategy: "frequently_bought_together"
        }
      end
    end

    private

    def embedding_based_recommendations(product, limit:)
      return [] unless product.embedding.present?

      similar_products = product.nearest_products(limit: limit)

      similar_products.map do |similar|
        {
          product_id: similar.id,
          sku: similar.sku,
          name: similar.name,
          price: similar.price.format,
          confidence: (1.0 - similar.neighbor_distance).round(2),
          reason: "Similar product profile",
          strategy: "embedding_similarity"
        }
      end
    end

    def category_based_recommendations(product, limit:)
      category = product.metadata["category"]
      return [] unless category

      similar_products = client.client_products
                               .where("metadata->>'category' = ?", category)
                               .where.not(id: product.id)
                               .limit(limit)

      similar_products.map do |similar|
        {
          product_id: similar.id,
          sku: similar.sku,
          name: similar.name,
          price: similar.price.format,
          confidence: 0.6,
          reason: "Same category: #{category}",
          strategy: "category_match"
        }
      end
    end

    def collaborative_filtering(product, limit:)
      # Find users who purchased this product
      users_who_purchased = Order
                              .joins(:order_items)
                              .where(client: client)
                              .where(order_items: { client_product_id: product.id })
                              .distinct
                              .pluck(:user_id)

      return [] if users_who_purchased.empty?

      # Find other products those users purchased
      other_products = OrderItem
                         .joins(:order)
                         .where(orders: { user_id: users_who_purchased, client: client })
                         .where.not(client_product_id: product.id)
                         .group(:client_product_id)
                         .count
                         .sort_by { |_product_id, count| -count }
                         .first(limit)

      total_users = users_who_purchased.count.to_f

      other_products.map do |(product_id, count)|
        other_product = client.client_products.find(product_id)
        confidence = count / total_users

        {
          product_id: other_product.id,
          sku: other_product.sku,
          name: other_product.name,
          price: other_product.price.format,
          confidence: confidence.round(2),
          reason: "Popular with similar customers",
          strategy: "collaborative_filtering"
        }
      end
    end
  end
end
