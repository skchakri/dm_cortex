# frozen_string_literal: true

module Ai
  class Translator < BaseService
    # Translate text to a single language
    def translate(text:, target_language:, source_language: nil, context: nil)
      check_quota!(estimate_tokens(text))

      ai_request = create_ai_request(
        request_type: :translation,
        model_name: model_name,
        payload_summary: "#{source_language || 'auto'} -> #{target_language}: #{text.truncate(100)}"
      )

      begin
        result = case provider
                 when :openai
                   OpenaiClient.translate(
                     text: text,
                     target_language: target_language,
                     source_language: source_language,
                     context: context
                   )
                 when :ollama
                   OllamaClient.translate(
                     text: text,
                     target_language: target_language,
                     source_language: source_language,
                     context: context
                   )
                 else
                   raise "Unsupported provider: #{provider}"
                 end

        record_success(
          ai_request,
          output_tokens: result[:completion_tokens],
          response_metadata: {
            model: result[:model],
            source_language: source_language,
            target_language: target_language
          },
          latency_ms: result[:latency_ms]
        )

        {
          translated_text: result[:content],
          source_language: source_language,
          target_language: target_language,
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

    # Translate to multiple languages (markets)
    def translate_multi_language(text:, target_markets:, source_language: nil, context: nil, convert_currency: false)
      results = {}
      errors = {}

      target_markets.each do |market_identifier|
        begin
          # Parse market identifier (e.g., "en-US", "es-MX")
          language_code = market_identifier.split("-").first
          target_language = language_name_from_code(language_code)

          translation_result = translate(
            text: text,
            target_language: target_language,
            source_language: source_language,
            context: context
          )

          # Handle currency conversion if requested
          if convert_currency && text.match?(/\$[\d,]+/)
            market = ClientMarket.find_by(market_id: market_identifier)
            if market
              translation_result[:translated_text] = convert_currency_in_text(
                translation_result[:translated_text],
                target_currency: market.country.currency_iso
              )
            end
          end

          results[market_identifier] = translation_result
        rescue StandardError => e
          errors[market_identifier] = e.message
          Rails.logger.error "Translation failed for #{market_identifier}: #{e.message}"
        end
      end

      {
        translations: results,
        errors: errors,
        success_count: results.count,
        error_count: errors.count
      }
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

    def estimate_tokens(text)
      # Rough estimate: 1 token ≈ 4 characters
      # Translation usually doubles the token count (input + output)
      (text.length / 4.0 * 2).ceil
    end

    def language_name_from_code(code)
      # Map of common language codes to full names
      language_map = {
        "en" => "English",
        "es" => "Spanish",
        "fr" => "French",
        "de" => "German",
        "it" => "Italian",
        "pt" => "Portuguese",
        "ja" => "Japanese",
        "zh" => "Chinese",
        "ko" => "Korean",
        "ar" => "Arabic",
        "hi" => "Hindi",
        "ru" => "Russian"
      }

      language_map[code.downcase] || code.upcase
    end

    def convert_currency_in_text(text, target_currency:)
      # This is a placeholder - would integrate with money-rails or exchange rate service
      # For now, just append currency code
      text.gsub(/\$(\d+(?:,\d{3})*(?:\.\d{2})?)/) do |match|
        amount = Regexp.last_match(1)
        "#{amount} #{target_currency}"
      end
    end
  end
end
