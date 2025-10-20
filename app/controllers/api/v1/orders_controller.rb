# frozen_string_literal: true

module Api
  module V1
    class OrdersController < BaseController
      # POST /api/v1/orders/ingest
      # Ingest order data for processing and analytics
      #
      # Parameters:
      #   - order (required): Order data hash
      #     - external_order_id (required): External system's order ID
      #     - user_email (required): User's email
      #     - status (optional): Order status (default: pending)
      #     - total_cents (optional): Total in cents
      #     - currency (optional): Currency code (default: USD)
      #     - market_id (optional): Market identifier
      #     - items (required): Array of order items
      #       - sku (required): Product SKU
      #       - quantity (required): Quantity ordered
      #       - unit_price_cents (optional): Price per unit in cents
      def ingest
        order_data = params.require(:order)

        # Find or create user
        user_email = order_data.require(:user_email)
        user = current_client.users.find_or_create_by!(email: user_email) do |u|
          u.password = SecureRandom.hex(16)
          u.role = :user
          u.status = :active
        end

        # Find market (if specified)
        market = if order_data[:market_id]
                   current_client.client_markets.find_by(market_id: order_data[:market_id])
                 else
                   current_client.client_markets.first
                 end

        # Create order
        order = Order.create!(
          client: current_client,
          user: user,
          client_market: market,
          external_order_id: order_data.require(:external_order_id),
          status: order_data[:status] || "pending",
          total_cents: order_data[:total_cents] || 0,
          currency: order_data[:currency] || "USD"
        )

        # Create order items
        items_data = order_data.require(:items)
        items_created = []

        items_data.each do |item_data|
          sku = item_data[:sku] || item_data["sku"]
          quantity = item_data[:quantity] || item_data["quantity"]

          product = current_client.client_products.find_by(sku: sku)

          unless product
            Rails.logger.warn "Product not found for SKU: #{sku}"
            next
          end

          unit_price_cents = item_data[:unit_price_cents] ||
                             item_data["unit_price_cents"] ||
                             product.price_cents

          order_item = order.order_items.create!(
            client_product: product,
            quantity: quantity,
            unit_price_cents: unit_price_cents,
            currency: order.currency
          )

          items_created << {
            id: order_item.id,
            product_id: product.id,
            sku: product.sku,
            quantity: quantity,
            unit_price: Money.new(unit_price_cents, order.currency).format
          }
        end

        # Calculate total if not provided
        if order.total_cents.zero? && items_created.any?
          total = items_created.sum { |item| item[:unit_price_cents] * item[:quantity] }
          order.update!(total_cents: total)
        end

        # Queue background job to process order (update purchase profiles, etc.)
        ProcessOrderIngestionJob.perform_later(order.id)

        render_success(
          {
            order_id: order.id,
            external_order_id: order.external_order_id,
            user_id: user.id,
            status: order.status,
            total: order.total.format,
            items_count: items_created.count,
            items: items_created
          },
          status: :created,
          meta: {
            message: "Order ingested successfully"
          }
        )
      rescue ActiveRecord::RecordInvalid => e
        Rails.logger.error "Order ingestion validation failed: #{e.message}"
        render_error(
          "Order ingestion failed",
          errors: e.record.errors.full_messages
        )
      rescue StandardError => e
        Rails.logger.error "Order ingestion failed: #{e.message}"
        Rails.logger.error e.backtrace.join("\n")
        render_error("Order ingestion failed: #{e.message}")
      end

      # GET /api/v1/orders/:id
      # Get order details
      def show
        order = current_client.orders.find(params[:id])

        render_success(
          {
            order_id: order.id,
            external_order_id: order.external_order_id,
            user_id: order.user_id,
            status: order.status,
            total: order.total.format,
            currency: order.currency,
            created_at: order.created_at,
            items: order.order_items.includes(:client_product).map do |item|
              {
                id: item.id,
                product_id: item.client_product_id,
                sku: item.client_product.sku,
                name: item.client_product.name,
                quantity: item.quantity,
                unit_price: item.unit_price.format,
                subtotal: item.total_price.format
              }
            end
          }
        )
      rescue StandardError => e
        Rails.logger.error "Failed to fetch order: #{e.message}"
        render_error("Failed to fetch order: #{e.message}")
      end

      # GET /api/v1/orders
      # List orders with optional filters
      def index
        orders = current_client.orders.order(created_at: :desc)

        # Apply filters
        orders = orders.where(status: params[:status]) if params[:status]
        orders = orders.where(user_id: params[:user_id]) if params[:user_id]
        orders = orders.where("created_at >= ?", params[:start_date]) if params[:start_date]
        orders = orders.where("created_at <= ?", params[:end_date]) if params[:end_date]

        # Pagination
        page = (params[:page] || 1).to_i
        per_page = [(params[:per_page] || 20).to_i, 100].min
        orders = orders.limit(per_page).offset((page - 1) * per_page)

        render_success(
          {
            orders: orders.map do |order|
              {
                order_id: order.id,
                external_order_id: order.external_order_id,
                user_id: order.user_id,
                status: order.status,
                total: order.total.format,
                created_at: order.created_at
              }
            end
          },
          meta: {
            page: page,
            per_page: per_page,
            total_count: current_client.orders.count
          }
        )
      rescue StandardError => e
        Rails.logger.error "Failed to list orders: #{e.message}"
        render_error("Failed to list orders: #{e.message}")
      end
    end
  end
end
