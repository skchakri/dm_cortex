# frozen_string_literal: true

class ProcessOrderIngestionJob < ApplicationJob
  queue_as :default

  # Process an ingested order to update purchase profiles and analytics
  #
  # @param order_id [String] UUID of the order
  def perform(order_id)
    order = Order.find(order_id)
    client = order.client
    user = order.user

    Current.client = client
    Current.user = user

    Rails.logger.info "Processing order ingestion for order #{order.external_order_id}"

    # Update or create purchase profile
    purchase_profile = user.purchase_profile || user.build_purchase_profile

    # Calculate purchase profile metrics
    completed_orders = user.orders.completed
    total_orders = completed_orders.count

    if total_orders > 0
      total_spent = completed_orders.sum(:total_cents)
      avg_order_value = total_spent / total_orders

      # Get favorite categories from order items
      category_counts = completed_orders
                          .joins(order_items: :client_product)
                          .group("client_products.metadata->>'category'")
                          .count
      favorite_categories = category_counts.sort_by { |_cat, count| -count }
                                           .first(5)
                                           .map(&:first)
                                           .compact

      # Calculate purchase frequency (days between orders)
      if total_orders > 1
        first_order = completed_orders.order(:created_at).first
        last_order = completed_orders.order(:created_at).last
        days_span = (last_order.created_at - first_order.created_at).to_i / 86400
        preferred_frequency = (days_span / (total_orders - 1)).round
      else
        preferred_frequency = 30 # Default to 30 days
      end

      # Update purchase profile
      purchase_profile.update!(
        client: client,
        order_count: total_orders,
        avg_order_value_cents: avg_order_value,
        currency: order.currency,
        favorite_categories: favorite_categories,
        preferred_frequency_days: preferred_frequency,
        last_purchase_at: last_order.created_at
      )

      Rails.logger.info "Updated purchase profile for user #{user.email}"

      # Generate embedding for purchase profile if it doesn't have one
      if purchase_profile.embedding.nil?
        embeddings_service = Ai::EmbeddingsService.new(client: client)
        embeddings_service.generate_purchase_profile_embedding(purchase_profile)
        Rails.logger.info "Generated embedding for purchase profile"
      end
    end

    Rails.logger.info "Completed processing order ingestion for order #{order.external_order_id}"
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "Order not found: #{e.message}"
    raise
  rescue StandardError => e
    Rails.logger.error "Failed to process order ingestion: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
    raise
  ensure
    Current.client = nil
    Current.user = nil
  end
end
