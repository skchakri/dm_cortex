# frozen_string_literal: true

module Api
  module V1
    class ContentController < BaseController
      # POST /api/v1/content/generate
      # Generate text content using AI
      #
      # Parameters:
      #   - prompt (required): The text prompt
      #   - context (optional): Hash of context information
      #   - max_tokens (optional): Maximum tokens to generate
      #   - temperature (optional): Creativity level (0.0-1.0)
      #   - format (optional): Output format (text, json, markdown, html)
      #   - system_message (optional): System instructions
      def generate
        prompt = params.require(:prompt)
        context = params[:context] || {}
        max_tokens = params[:max_tokens]&.to_i
        temperature = params[:temperature]&.to_f
        format = params[:format]&.to_sym
        system_message = params[:system_message]

        generator = Ai::TextGenerator.new(
          client: current_client,
          user: current_user
        )

        result = if format.present? && format != :text
                   generator.generate_structured(
                     prompt: prompt,
                     format: format,
                     context: context
                   )
        else
                   generator.generate(
                     prompt: prompt,
                     context: context,
                     max_tokens: max_tokens,
                     temperature: temperature,
                     system_message: system_message
                   )
        end

        render_success(
          result,
          meta: {
            quota_remaining: current_client.token_quota_remaining,
            provider: result[:provider]
          }
        )
      rescue StandardError => e
        Rails.logger.error "Content generation failed: #{e.message}"
        Rails.logger.error e.backtrace.join("\n")
        render_error("Content generation failed: #{e.message}")
      end

      # POST /api/v1/content/translate
      # Translate text to one or more languages
      #
      # Parameters:
      #   - text (required): Text to translate
      #   - target_language (optional): Single target language
      #   - target_markets (optional): Array of market identifiers (e.g., ["en-US", "es-MX"])
      #   - source_language (optional): Source language (auto-detect if not specified)
      #   - context (optional): Additional context for translation
      #   - convert_currency (optional): Convert currency values (default: false)
      def translate
        text = params.require(:text)
        target_language = params[:target_language]
        target_markets = params[:target_markets]
        source_language = params[:source_language]
        context = "ignore if there are any HTML tags in the text and ignore variables like {variable_name}"
        context = params[:context] + ", " + context if params[:context]
        convert_currency = params[:convert_currency] == true || params[:convert_currency] == "true"

        translator = Ai::Translator.new(
          client: current_client,
          user: current_user
        )

        result = if target_markets.present?
                   translator.translate_multi_language(
                     text: text,
                     target_markets: target_markets,
                     source_language: source_language,
                     context: context,
                     convert_currency: convert_currency
                   )
        elsif target_language.present?
                   translator.translate(
                     text: text,
                     target_language: target_language,
                     source_language: source_language,
                     context: context
                   )
        else
                   raise ActionController::ParameterMissing, "target_language or target_markets required"
        end

        render_success(
          result,
          meta: {
            quota_remaining: current_client.token_quota_remaining
          }
        )
      rescue StandardError => e
        Rails.logger.error "Translation failed: #{e.message}"
        Rails.logger.error e.backtrace.join("\n")
        render_error("Translation failed: #{e.message}")
      end

      # POST /api/v1/content/embed
      # Generate embedding vector for text
      #
      # Parameters:
      #   - text (required): Text to embed
      #   - force_provider (optional): Force specific provider (openai, ollama)
      def embed
        text = params.require(:text)
        force_provider = params[:force_provider]&.to_sym

        embeddings_service = Ai::EmbeddingsService.new(
          client: current_client,
          user: current_user
        )

        result = embeddings_service.generate(
          text: text,
          force_provider: force_provider
        )

        render_success(
          result,
          meta: {
            quota_remaining: current_client.token_quota_remaining
          }
        )
      rescue StandardError => e
        Rails.logger.error "Embedding generation failed: #{e.message}"
        render_error("Embedding generation failed: #{e.message}")
      end
    end
  end
end
