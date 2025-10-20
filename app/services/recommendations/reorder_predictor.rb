# frozen_string_literal: true

module Recommendations
  class ReorderPredictor
    attr_reader :user, :client

    def initialize(user:)
      @user = user
      @client = user.client
    end

    # Predict products the user is likely to reorder
    #
    # @param limit [Integer] Number of recommendations to return
    # @param min_confidence [Float] Minimum confidence score (0.0-1.0)
    # @return [Array<Hash>] Recommendations with confidence scores
    def predict(limit: 10, min_confidence: 0.3)
      recommendations = []

      # Strategy 1: Recent purchases (higher weight)
      recent_products = products_from_recent_orders(days: 90)
      recent_products.each_with_index do |(product, count), index|
        confidence = calculate_reorder_confidence(product, purchase_count: count)
        next if confidence < min_confidence

        recommendations << build_recommendation(
          product: product,
          confidence: confidence,
          reason: "Previously purchased #{count} time(s)",
          strategy: "recent_purchases"
        )
      end

      # Strategy 2: Replenishment based on purchase frequency
      if user.purchase_profile&.preferred_frequency_days
        replenishment_products = predict_replenishment
        replenishment_products.each do |product, data|
          confidence = data[:confidence]
          next if confidence < min_confidence

          recommendations << build_recommendation(
            product: product,
            confidence: confidence,
            reason: "Due for replenishment (avg. #{user.purchase_profile.preferred_frequency_days} days)",
            strategy: "replenishment"
          )
        end
      end

      # Strategy 3: Category preferences
      if user.purchase_profile&.favorite_categories&.any?
        category_products = products_from_favorite_categories
        category_products.each do |product|
          # Skip if already in recommendations
          next if recommendations.any? { |r| r[:product_id] == product.id }

          confidence = 0.5 # Medium confidence for category match
          next if confidence < min_confidence

          category = product.metadata["category"]
          recommendations << build_recommendation(
            product: product,
            confidence: confidence,
            reason: "Matches favorite category: #{category}",
            strategy: "category_preference"
          )
        end
      end

      # Sort by confidence and limit
      recommendations.sort_by { |r| -r[:confidence] }.first(limit)
    end

    private

    def products_from_recent_orders(days: 90)
      user.orders
          .completed
          .where("created_at > ?", days.days.ago)
          .joins(:order_items)
          .group("order_items.client_product_id")
          .count
          .sort_by { |_product_id, count| -count }
          .map { |product_id, count| [client.client_products.find(product_id), count] }
    end

    def calculate_reorder_confidence(product, purchase_count:)
      base_confidence = 0.7

      # Increase confidence based on purchase frequency
      frequency_boost = [purchase_count * 0.05, 0.2].min

      # Check if product was purchased recently
      last_purchase = user.orders
                          .completed
                          .joins(:order_items)
                          .where(order_items: { client_product_id: product.id })
                          .order(:created_at)
                          .last

      recency_boost = if last_purchase && last_purchase.created_at > 30.days.ago
                        0.1
                      elsif last_purchase && last_purchase.created_at > 60.days.ago
                        0.05
                      else
                        0.0
                      end

      [base_confidence + frequency_boost + recency_boost, 1.0].min
    end

    def predict_replenishment
      return {} unless user.purchase_profile

      frequency_days = user.purchase_profile.preferred_frequency_days
      last_purchase_at = user.purchase_profile.last_purchase_at

      return {} unless last_purchase_at

      days_since_purchase = (Time.current - last_purchase_at).to_i / 86400

      # Find products that might need replenishment
      products = {}

      user.orders.completed.joins(:order_items).distinct.pluck("order_items.client_product_id").each do |product_id|
        product = client.client_products.find(product_id)

        # Calculate confidence based on how close we are to the replenishment date
        expected_replenishment_days = frequency_days
        days_ratio = days_since_purchase.to_f / expected_replenishment_days

        confidence = if days_ratio >= 0.9
                       0.8 # Very high confidence if close to or past replenishment date
                     elsif days_ratio >= 0.7
                       0.6 # Medium-high confidence
                     elsif days_ratio >= 0.5
                       0.4 # Medium confidence
                     else
                       0.2 # Low confidence
                     end

        products[product] = {
          confidence: confidence,
          days_since_purchase: days_since_purchase,
          expected_days: expected_replenishment_days
        }
      end

      products
    end

    def products_from_favorite_categories
      return [] unless user.purchase_profile&.favorite_categories&.any?

      # Get product IDs user has already purchased
      purchased_product_ids = user.orders
                                  .joins(:order_items)
                                  .pluck("order_items.client_product_id")
                                  .uniq

      # Find products from favorite categories that user hasn't purchased
      client.client_products
            .where("metadata->>'category' IN (?)", user.purchase_profile.favorite_categories)
            .where.not(id: purchased_product_ids)
            .limit(5)
    end

    def build_recommendation(product:, confidence:, reason:, strategy:)
      {
        product_id: product.id,
        sku: product.sku,
        name: product.name,
        price: product.price.format,
        confidence: confidence.round(2),
        reason: reason,
        strategy: strategy
      }
    end
  end
end
