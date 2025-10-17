# frozen_string_literal: true

module Ai
  class BaseService
    attr_reader :client, :user, :provider

    def initialize(client, user = nil, provider: nil)
      @client = client
      @user = user
      @provider = provider || determine_provider
    end

    private

    # Determine which AI provider to use based on client settings and availability
    def determine_provider
      # Priority: Client preference -> OpenAI -> Ollama
      return client.default_model_provider if client.respond_to?(:default_model_provider)
      return :openai if openai_available?
      return :ollama if ollama_available?

      raise "No AI provider available"
    end

    def openai_available?
      ENV["OPENAI_API_KEY"].present?
    end

    def ollama_available?
      # Quick connectivity check
      uri = URI("#{OLLAMA_CONFIG[:base_url]}/api/tags")
      response = Net::HTTP.get_response(uri)
      response.is_a?(Net::HTTPSuccess)
    rescue StandardError
      false
    end

    # Create AI request record for tracking
    def create_ai_request(request_type:, model_name:, input_tokens: 0, payload_summary: nil, context_hash: nil)
      AiRequest.create!(
        client: client,
        user: user,
        request_type: request_type,
        ai_model: model_name,
        provider: provider.to_s,
        input_tokens: input_tokens,
        payload_summary: payload_summary,
        context_hash: context_hash,
        status: "processing"
      )
    end

    # Record successful AI response
    def record_success(ai_request, output_tokens:, response_metadata: {}, latency_ms:)
      ai_request.mark_completed!(
        output_tokens: output_tokens,
        response_metadata: response_metadata,
        latency_ms: latency_ms
      )

      # Update token usage tracking
      record_token_usage(ai_request)
    end

    # Record failed AI response
    def record_failure(ai_request, error_message)
      ai_request.mark_failed!(error_message)
    end

    # Track token usage for quota management
    def record_token_usage(ai_request)
      period_start = Time.current.beginning_of_month
      period_end = Time.current.end_of_month

      TokenUsage.create!(
        client: client,
        user: user,
        period_start: period_start,
        period_end: period_end,
        prompt_tokens: ai_request.input_tokens,
        completion_tokens: ai_request.ai_response&.output_tokens || 0,
        image_generations: ai_request.request_type == "image_generation" ? 1 : 0
      )
    rescue ActiveRecord::RecordNotUnique
      # Handle duplicate token usage record (shouldn't happen but just in case)
      Rails.logger.warn "Duplicate token usage record for request #{ai_request.id}"
    end

    # Check if client has sufficient quota
    def check_quota!(estimated_tokens = 1000)
      remaining = client.token_quota_remaining

      if remaining.finite? && remaining < estimated_tokens
        raise QuotaExceededError, "Client #{client.name} has insufficient token quota"
      end

      if user && user.monthly_limit
        user_remaining = user.token_quota_remaining
        if user_remaining.finite? && user_remaining < estimated_tokens
          raise QuotaExceededError, "User #{user.email} has insufficient token quota"
        end
      end
    end

    # Custom error for quota exceeded
    class QuotaExceededError < StandardError; end
  end
end
