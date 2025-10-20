class ClientPortal::OrdersController < ClientPortal::BaseController
  before_action :set_order, only: [:show]

  def index
    @orders = current_client.orders.order(created_at: :desc).page(params[:page]).per(25)
  end

  def show
  end

  def import
  end

  def import_csv
    unless params[:file].present?
      redirect_to import_client_portal_orders_path, alert: "Please select a CSV file to upload"
      return
    end

    require 'csv'

    success_count = 0
    error_count = 0
    errors = []

    CSV.foreach(params[:file].path, headers: true, header_converters: :symbol) do |row|
      begin
        # Find or create user
        user = current_client.users.find_or_create_by!(email: row[:user_email]) do |u|
          u.password = SecureRandom.hex(16)
          u.role = :user
        end

        # Create order
        order = current_client.orders.create!(
          user: user,
          order_number: row[:order_number] || SecureRandom.hex(8),
          order_date: row[:order_date] ? Date.parse(row[:order_date]) : Date.today,
          total_amount: row[:total_amount]&.to_f || 0,
          status: row[:status] || 'pending',
          items: parse_order_items(row[:items])
        )

        success_count += 1
      rescue => e
        error_count += 1
        errors << "Row #{row.to_h}: #{e.message}"
      end
    end

    if error_count > 0
      flash[:alert] = "Imported #{success_count} orders with #{error_count} errors. Errors: #{errors.first(5).join('; ')}"
    else
      flash[:notice] = "Successfully imported #{success_count} orders"
    end

    redirect_to client_portal_orders_path
  end

  private

  def set_order
    @order = current_client.orders.find(params[:id])
  end

  def parse_order_items(items_string)
    return [] unless items_string.present?

    # Expected format: "SKU1:2,SKU2:1" (SKU:quantity pairs)
    items_string.split(',').map do |item|
      sku, quantity = item.split(':')
      { sku: sku.strip, quantity: quantity.to_i }
    end
  end
end
