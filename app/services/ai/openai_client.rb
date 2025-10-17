# frozen_string_literal: true

module Ai
  class OpenaiClient
    class << self
      # Generate text completion using OpenAI
      def generate_text(prompt:, model: nil, max_tokens: nil, temperature: nil, system_message: nil)
        model ||= OPENAI_CONFIG[:text_model]
        max_tokens ||= OPENAI_CONFIG[:max_tokens]
        temperature ||= OPENAI_CONFIG[:temperature]

        messages = []
        messages << { role: "system", content: system_message } if system_message
        messages << { role: "user", content: prompt }

        start_time = Time.current

        response = client.chat(
          parameters: {
            model: model,
            messages: messages,
            max_tokens: max_tokens,
            temperature: temperature
          }
        )

        latency_ms = ((Time.current - start_time) * 1000).to_i

        {
          content: response.dig("choices", 0, "message", "content"),
          prompt_tokens: response.dig("usage", "prompt_tokens"),
          completion_tokens: response.dig("usage", "completion_tokens"),
          total_tokens: response.dig("usage", "total_tokens"),
          model: response["model"],
          latency_ms: latency_ms,
          raw_response: response
        }
      end

      # Generate embeddings using OpenAI
      def generate_embedding(text:, model: nil)
        model ||= OPENAI_CONFIG[:embedding_model]

        start_time = Time.current

        response = client.embeddings(
          parameters: {
            model: model,
            input: text
          }
        )

        latency_ms = ((Time.current - start_time) * 1000).to_i

        {
          embedding: response.dig("data", 0, "embedding"),
          prompt_tokens: response.dig("usage", "prompt_tokens"),
          model: response["model"],
          latency_ms: latency_ms,
          raw_response: response
        }
      end

      # Generate image using DALL-E
      def generate_image(prompt:, size: "1024x1024", quality: "standard", style: "vivid")
        start_time = Time.current

        response = client.images.generate(
          parameters: {
            model: OPENAI_CONFIG[:image_model],
            prompt: prompt,
            size: size,
            quality: quality,
            style: style,
            n: 1
          }
        )

        latency_ms = ((Time.current - start_time) * 1000).to_i

        {
          url: response.dig("data", 0, "url"),
          revised_prompt: response.dig("data", 0, "revised_prompt"),
          model: OPENAI_CONFIG[:image_model],
          latency_ms: latency_ms,
          raw_response: response
        }
      end

      # Translate text using OpenAI
      def translate(text:, target_language:, source_language: nil, context: nil)
        system_message = "You are a professional translator."

        prompt_parts = []
        prompt_parts << "Translate the following text to #{target_language}."
        prompt_parts << "Source language: #{source_language}" if source_language
        prompt_parts << "Context: #{context}" if context
        prompt_parts << "\nText to translate:\n#{text}"
        prompt_parts << "\nProvide only the translation, no explanations."

        generate_text(
          prompt: prompt_parts.join("\n"),
          system_message: system_message,
          temperature: 0.3 # Lower temperature for more consistent translations
        )
      end

      private

      def client
        @client ||= OpenAI::Client.new
      end
    end
  end
end
