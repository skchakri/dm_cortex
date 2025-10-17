# frozen_string_literal: true

require "net/http"
require "json"

module Ai
  class OllamaClient
    class << self
      # Generate text completion using Ollama
      def generate_text(prompt:, model: nil, system_message: nil, temperature: 0.7)
        model ||= OLLAMA_CONFIG[:text_model]

        payload = {
          model: model,
          prompt: prompt,
          stream: false,
          options: {
            temperature: temperature
          }
        }

        payload[:system] = system_message if system_message

        start_time = Time.current
        response = post_request("/api/generate", payload)
        latency_ms = ((Time.current - start_time) * 1000).to_i

        {
          content: response["response"],
          prompt_tokens: response["prompt_eval_count"] || 0,
          completion_tokens: response["eval_count"] || 0,
          total_tokens: (response["prompt_eval_count"] || 0) + (response["eval_count"] || 0),
          model: response["model"],
          latency_ms: latency_ms,
          raw_response: response
        }
      end

      # Generate embeddings using Ollama
      def generate_embedding(text:, model: nil)
        model ||= OLLAMA_CONFIG[:embedding_model]

        payload = {
          model: model,
          prompt: text
        }

        start_time = Time.current
        response = post_request("/api/embeddings", payload)
        latency_ms = ((Time.current - start_time) * 1000).to_i

        {
          embedding: response["embedding"],
          prompt_tokens: 0, # Ollama doesn't provide token count for embeddings
          model: model,
          latency_ms: latency_ms,
          raw_response: response
        }
      end

      # Translate text using Ollama
      def translate(text:, target_language:, source_language: nil, context: nil, model: nil)
        model ||= OLLAMA_CONFIG[:text_model]

        system_message = "You are a professional translator. Provide only the translation without explanations."

        prompt_parts = []
        prompt_parts << "Translate the following text to #{target_language}."
        prompt_parts << "Source language: #{source_language}" if source_language
        prompt_parts << "Context: #{context}" if context
        prompt_parts << "\nText to translate:\n#{text}"

        generate_text(
          prompt: prompt_parts.join("\n"),
          system_message: system_message,
          model: model,
          temperature: 0.3
        )
      end

      # Chat completion with conversation history
      def chat(messages:, model: nil, temperature: 0.7)
        model ||= OLLAMA_CONFIG[:text_model]

        # Convert messages to Ollama format
        prompt = messages.map { |msg| "#{msg[:role]}: #{msg[:content]}" }.join("\n")

        generate_text(
          prompt: prompt,
          model: model,
          temperature: temperature
        )
      end

      # List available models
      def list_models
        response = get_request("/api/tags")
        response["models"] || []
      end

      # Check if a specific model is available
      def model_available?(model_name)
        list_models.any? { |m| m["name"] == model_name }
      end

      # Pull a model (for background job usage)
      def pull_model(model_name)
        payload = { name: model_name, stream: false }
        post_request("/api/pull", payload)
      end

      private

      def post_request(endpoint, payload)
        uri = URI("#{OLLAMA_CONFIG[:base_url]}#{endpoint}")

        http = Net::HTTP.new(uri.host, uri.port)
        http.read_timeout = OLLAMA_CONFIG[:timeout]

        request = Net::HTTP::Post.new(uri.path)
        request["Content-Type"] = "application/json"
        request.body = payload.to_json

        response = http.request(request)

        unless response.is_a?(Net::HTTPSuccess)
          raise OllamaError, "Ollama request failed: #{response.code} - #{response.body}"
        end

        JSON.parse(response.body)
      rescue JSON::ParserError => e
        raise OllamaError, "Invalid JSON response from Ollama: #{e.message}"
      rescue StandardError => e
        raise OllamaError, "Ollama connection error: #{e.message}"
      end

      def get_request(endpoint)
        uri = URI("#{OLLAMA_CONFIG[:base_url]}#{endpoint}")

        http = Net::HTTP.new(uri.host, uri.port)
        http.read_timeout = OLLAMA_CONFIG[:timeout]

        request = Net::HTTP::Get.new(uri.path)
        response = http.request(request)

        unless response.is_a?(Net::HTTPSuccess)
          raise OllamaError, "Ollama request failed: #{response.code} - #{response.body}"
        end

        JSON.parse(response.body)
      rescue JSON::ParserError => e
        raise OllamaError, "Invalid JSON response from Ollama: #{e.message}"
      rescue StandardError => e
        raise OllamaError, "Ollama connection error: #{e.message}"
      end
    end

    class OllamaError < StandardError; end
  end
end
