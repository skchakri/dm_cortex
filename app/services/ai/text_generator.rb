# frozen_string_literal: true

module Ai
  class TextGenerator < BaseService
    # Generate text content
    def generate(prompt:, context: {}, max_tokens: nil, temperature: nil, system_message: nil)
      check_quota!(max_tokens || 1000)

      # Enhance prompt with context
      enhanced_prompt = build_prompt_with_context(prompt, context)

      # Create tracking record
      ai_request = create_ai_request(
        request_type: :text_generation,
        model_name: model_name,
        payload_summary: prompt.truncate(200),
        context_hash: Digest::SHA256.hexdigest(context.to_json)
      )

      begin
        # Generate using appropriate provider
        result = case provider
                 when :openai
                   OpenaiClient.generate_text(
                     prompt: enhanced_prompt,
                     max_tokens: max_tokens,
                     temperature: temperature,
                     system_message: system_message
                   )
                 when :ollama
                   OllamaClient.generate_text(
                     prompt: enhanced_prompt,
                     system_message: system_message,
                     temperature: temperature || 0.7
                   )
                 else
                   raise "Unsupported provider: #{provider}"
                 end

        # Record success
        record_success(
          ai_request,
          output_tokens: result[:completion_tokens],
          response_metadata: {
            model: result[:model],
            prompt_tokens: result[:prompt_tokens],
            total_tokens: result[:total_tokens]
          },
          latency_ms: result[:latency_ms]
        )

        {
          content: result[:content],
          tokens_used: result[:total_tokens],
          model: result[:model],
          provider: provider,
          request_id: ai_request.id
        }
      rescue StandardError => e
        record_failure(ai_request, e.message)
        raise
      end
    end

    # Generate structured content (JSON, markdown, etc.)
    def generate_structured(prompt:, format: :json, context: {})
      system_message = case format
                       when :json
                         "You are a helpful assistant that outputs only valid JSON. Do not include explanations outside the JSON."
                       when :markdown
                         "You are a helpful assistant that outputs well-formatted markdown content."
                       when :html
                         "You are a helpful assistant that outputs valid, semantic HTML."
                       else
                         nil
                       end

      result = generate(
        prompt: prompt,
        context: context,
        system_message: system_message,
        temperature: 0.5 # Lower temperature for structured output
      )

      # Parse JSON if requested
      if format == :json
        begin
          parsed_content = JSON.parse(result[:content])
          result[:parsed_content] = parsed_content
        rescue JSON::ParserError => e
          Rails.logger.error "Failed to parse JSON from AI response: #{e.message}"
          result[:parse_error] = e.message
        end
      end

      result
    end

    private

    def model_name
      case provider
      when :openai
        OPENAI_CONFIG[:text_model]
      when :ollama
        OLLAMA_CONFIG[:text_model]
      end
    end

    def build_prompt_with_context(prompt, context)
      return prompt if context.empty?

      context_str = context.map { |k, v| "#{k}: #{v}" }.join("\n")

      <<~PROMPT
        Context:
        #{context_str}

        #{prompt}
      PROMPT
    end
  end
end
