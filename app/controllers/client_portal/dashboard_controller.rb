# frozen_string_literal: true

module ClientPortal
  class DashboardController < BaseController
    def index
      @stats = calculate_client_stats
      @recent_requests = current_client.ai_requests
                                       .includes(:user)
                                       .order(created_at: :desc)
                                       .limit(10)
      @usage_trend = calculate_usage_trend
      @quota_status = calculate_quota_status
    end

    private

    def calculate_client_stats
      current_month_start = Time.current.beginning_of_month

      {
        total_users: current_client.users.count,
        active_users: current_client.users.where(status: "active").count,
        total_products: current_client.client_products.count,
        products_with_embeddings: current_client.client_products.where.not(embedding: nil).count,
        total_orders: current_client.orders.count,
        orders_this_month: current_client.orders.where("created_at >= ?", current_month_start).count,

        # AI Usage
        ai_requests_this_month: current_client.ai_requests
                                              .where("created_at >= ?", current_month_start)
                                              .count,
        tokens_used_this_month: current_client.token_usages
                                              .where("period_start >= ?", current_month_start)
                                              .sum("prompt_tokens + completion_tokens"),
        images_generated_this_month: current_client.token_usages
                                                   .where("period_start >= ?", current_month_start)
                                                   .sum(:image_generations)
      }
    end

    def calculate_usage_trend
      # Last 7 days of token usage
      (6.downto(0)).map do |days_ago|
        date = days_ago.days.ago.to_date
        tokens = current_client.ai_requests
                               .where("DATE(created_at) = ?", date)
                               .sum("input_tokens + COALESCE((SELECT output_tokens FROM ai_responses WHERE ai_responses.ai_request_id = ai_requests.id), 0)")

        {
          date: date.strftime("%b %d"),
          tokens: tokens
        }
      end
    end

    def calculate_quota_status
      tokens_remaining = current_client.token_quota_remaining
      quota = current_client.monthly_token_quota || Float::INFINITY

      {
        tokens_remaining: tokens_remaining,
        tokens_quota: quota,
        tokens_used: quota.finite? ? quota - tokens_remaining : 0,
        usage_percentage: quota.finite? ? ((quota - tokens_remaining).to_f / quota * 100).round(1) : 0,
        image_quota: current_client.image_quota,
        images_used_this_month: current_client.token_usages
                                              .where("period_start >= ?", Time.current.beginning_of_month)
                                              .sum(:image_generations)
      }
    end
  end
end
