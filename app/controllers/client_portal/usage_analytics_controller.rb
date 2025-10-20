# frozen_string_literal: true

module ClientPortal
  class UsageAnalyticsController < BaseController
    def index
      @client = current_client
      @current_period_start = Time.current.beginning_of_month
      @current_period_end = Time.current.end_of_month

      # Current month usage
      @current_month_usage = calculate_current_month_usage

      # Daily usage for the current month (for chart)
      @daily_usage = calculate_daily_usage

      # Model breakdown
      @model_usage = calculate_model_usage

      # Recent AI requests
      @recent_requests = @client.ai_requests
                                .order(created_at: :desc)
                                .limit(20)
                                .includes(:user)
    end

    private

    def calculate_current_month_usage
      token_usage = @client.token_usages
                           .where("period_start >= ?", @current_period_start)
                           .sum("prompt_tokens + completion_tokens")

      image_usage = @client.token_usages
                           .where("period_start >= ?", @current_period_start)
                           .sum(:image_generations)

      requests_count = @client.ai_requests
                              .where("created_at >= ?", @current_period_start)
                              .count

      {
        tokens: token_usage,
        images: image_usage,
        requests: requests_count,
        token_quota: @client.monthly_token_quota,
        image_quota: @client.image_quota,
        token_remaining: @client.token_quota_remaining,
        image_remaining: @client.image_quota_remaining
      }
    end

    def calculate_daily_usage
      # Get daily token usage for the current month
      daily_data = @client.token_usages
                          .where("period_start >= ?", @current_period_start)
                          .group("DATE(period_start)")
                          .select("DATE(period_start) as date, SUM(prompt_tokens + completion_tokens) as tokens, SUM(image_generations) as images")
                          .order("date")

      # Fill in missing days with zero values
      result = {}
      (@current_period_start.to_date..Time.current.to_date).each do |date|
        result[date.to_s] = { tokens: 0, images: 0 }
      end

      daily_data.each do |day|
        result[day.date.to_s] = {
          tokens: day.tokens.to_i,
          images: day.images.to_i
        }
      end

      result
    end

    def calculate_model_usage
      # Get usage by model from AI requests
      @client.ai_requests
             .joins(:ai_response)
             .where("ai_requests.created_at >= ?", @current_period_start)
             .group(:ai_model)
             .select("ai_model, COUNT(*) as count, SUM(input_tokens) as input_tokens, SUM(output_tokens) as output_tokens")
             .order("count DESC")
    end
  end
end
