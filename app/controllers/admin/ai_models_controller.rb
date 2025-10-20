# frozen_string_literal: true

module Admin
  class AiModelsController < BaseController
    def index
      @openai_config = OPENAI_CONFIG
      @ollama_config = OLLAMA_CONFIG
      @openai_available = ENV["OPENAI_API_KEY"].present?
      @ollama_available = check_ollama_availability

      # Get available models
      @openai_models = openai_models_list
      @ollama_models = ollama_models_list if @ollama_available

      # System-wide usage statistics
      @total_ai_requests = AiRequest.count
      @total_tokens_used = TokenUsage.sum("prompt_tokens + completion_tokens")
      @total_images_generated = TokenUsage.sum(:image_generations)

      # Model usage breakdown - join with ai_responses for latency
      @model_usage_stats = AiRequest.joins(:ai_response)
                                    .group(:ai_model)
                                    .select("ai_model, COUNT(*) as request_count, AVG(ai_responses.latency_ms) as avg_latency")
                                    .order("request_count DESC")
    end

    private

    def check_ollama_availability
      uri = URI("#{OLLAMA_CONFIG[:base_url]}/api/tags")
      response = Net::HTTP.get_response(uri)
      response.is_a?(Net::HTTPSuccess)
    rescue StandardError
      false
    end

    def openai_models_list
      [
        {
          id: "gpt-4o",
          name: "GPT-4o",
          type: "Text Generation",
          context_window: "128K tokens",
          training_data: "Up to Oct 2023",
          capabilities: ["Text", "Vision", "Function Calling"],
          pricing: "$5.00 / 1M input tokens, $15.00 / 1M output tokens"
        },
        {
          id: "gpt-4o-mini",
          name: "GPT-4o Mini",
          type: "Text Generation",
          context_window: "128K tokens",
          training_data: "Up to Oct 2023",
          capabilities: ["Text", "Vision", "Function Calling"],
          pricing: "$0.15 / 1M input tokens, $0.60 / 1M output tokens"
        },
        {
          id: "gpt-4-turbo",
          name: "GPT-4 Turbo",
          type: "Text Generation",
          context_window: "128K tokens",
          training_data: "Up to Apr 2023",
          capabilities: ["Text", "Vision", "Function Calling"],
          pricing: "$10.00 / 1M input tokens, $30.00 / 1M output tokens"
        },
        {
          id: "gpt-3.5-turbo",
          name: "GPT-3.5 Turbo",
          type: "Text Generation",
          context_window: "16K tokens",
          training_data: "Up to Sep 2021",
          capabilities: ["Text", "Function Calling"],
          pricing: "$0.50 / 1M input tokens, $1.50 / 1M output tokens"
        },
        {
          id: "text-embedding-3-small",
          name: "Text Embedding 3 Small",
          type: "Embeddings",
          context_window: "8K tokens",
          dimensions: "1536",
          capabilities: ["Embeddings"],
          pricing: "$0.02 / 1M tokens"
        },
        {
          id: "text-embedding-3-large",
          name: "Text Embedding 3 Large",
          type: "Embeddings",
          context_window: "8K tokens",
          dimensions: "3072",
          capabilities: ["Embeddings"],
          pricing: "$0.13 / 1M tokens"
        },
        {
          id: "dall-e-3",
          name: "DALL·E 3",
          type: "Image Generation",
          quality: "HD",
          sizes: ["1024x1024", "1792x1024", "1024x1792"],
          capabilities: ["Image Generation"],
          pricing: "$0.040 / image (standard), $0.080 / image (HD)"
        }
      ]
    end

    def ollama_models_list
      [
        {
          id: "qwen2.5:14b",
          name: "Qwen 2.5 (14B)",
          type: "Text Generation",
          parameters: "14B",
          context_window: "32K tokens",
          capabilities: ["Text", "Multilingual"],
          local: true
        },
        {
          id: "llama3.2:latest",
          name: "Llama 3.2",
          type: "Text Generation",
          parameters: "8B/70B",
          context_window: "128K tokens",
          capabilities: ["Text", "Multilingual"],
          local: true
        },
        {
          id: "mistral:latest",
          name: "Mistral",
          type: "Text Generation",
          parameters: "7B",
          context_window: "32K tokens",
          capabilities: ["Text", "Fast Inference"],
          local: true
        },
        {
          id: "nomic-embed-text",
          name: "Nomic Embed Text",
          type: "Embeddings",
          dimensions: "768",
          context_window: "8K tokens",
          capabilities: ["Embeddings"],
          local: true
        }
      ]
    end
  end
end
