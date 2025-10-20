# frozen_string_literal: true

module Admin
  class DashboardController < BaseController
    def index
      @stats = calculate_system_stats
      @recent_clients = Client.order(created_at: :desc).limit(5)
      @recent_requests = AiRequest.includes(:client, :user).order(created_at: :desc).limit(10)
      @top_clients_by_usage = top_clients_by_token_usage
    end

    private

    def calculate_system_stats
      current_month_start = Time.current.beginning_of_month

      {
        total_clients: Client.count,
        active_clients: Client.where(status: "active").count,
        total_users: User.count,
        total_products: ClientProduct.count,

        # AI Usage Stats
        total_ai_requests: AiRequest.count,
        ai_requests_this_month: AiRequest.where("created_at >= ?", current_month_start).count,

        # Token Usage Stats
        tokens_this_month: TokenUsage.where("period_start >= ?", current_month_start)
                                     .sum("prompt_tokens + completion_tokens"),
        images_this_month: TokenUsage.where("period_start >= ?", current_month_start)
                                     .sum(:image_generations),

        # Request Status Distribution
        completed_requests: AiRequest.where(status: "completed").count,
        failed_requests: AiRequest.where(status: "failed").count,
        pending_requests: AiRequest.where(status: "pending").count
      }
    end

    def top_clients_by_token_usage
      current_month_start = Time.current.beginning_of_month

      TokenUsage.where("period_start >= ?", current_month_start)
                .group(:client_id)
                .sum("prompt_tokens + completion_tokens")
                .sort_by { |_client_id, tokens| -tokens }
                .first(5)
                .map do |client_id, tokens|
                  {
                    client: Client.find(client_id),
                    tokens: tokens
                  }
                end
    end
  end
end
