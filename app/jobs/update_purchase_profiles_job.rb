# frozen_string_literal: true

class UpdatePurchaseProfilesJob < ApplicationJob
  queue_as :default

  # Update purchase profiles for all users with recent orders
  # This runs as a scheduled job (daily)
  def perform
    Rails.logger.info "Starting purchase profile updates"

    Client.find_each do |client|
      Current.client = client

      # Find users with orders in the last 7 days
      recent_order_user_ids = client.orders
                                    .where("created_at > ?", 7.days.ago)
                                    .pluck(:user_id)
                                    .uniq

      if recent_order_user_ids.empty?
        Rails.logger.info "Client #{client.name}: No recent orders"
        next
      end

      Rails.logger.info "Client #{client.name}: Updating profiles for #{recent_order_user_ids.count} users"

      recent_order_user_ids.each do |user_id|
        # Find the most recent order for this user
        recent_order = client.orders.where(user_id: user_id).order(:created_at).last

        if recent_order
          ProcessOrderIngestionJob.perform_later(recent_order.id)
        end
      end

      Rails.logger.info "Client #{client.name}: Queued #{recent_order_user_ids.count} profile update jobs"
    ensure
      Current.client = nil
    end

    Rails.logger.info "Completed purchase profile updates"
  rescue StandardError => e
    Rails.logger.error "Failed to update purchase profiles: #{e.message}"
    raise
  end
end
