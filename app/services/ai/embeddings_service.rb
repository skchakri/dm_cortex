# frozen_string_literal: true

module Ai
  class EmbeddingsService < BaseService
    # Generate embedding for text
    def generate(text:, force_provider: nil)
      check_quota!(100) # Embeddings use fewer tokens

      selected_provider = force_provider || provider

      ai_request = create_ai_request(
        request_type: :embedding,
        model_name: embedding_model_name(selected_provider),
        payload_summary: text.truncate(100)
      )

      begin
        result = case selected_provider
                 when :openai
                   OpenaiClient.generate_embedding(text: text)
                 when :ollama
                   OllamaClient.generate_embedding(text: text)
                 else
                   raise "Unsupported provider: #{selected_provider}"
                 end

        record_success(
          ai_request,
          output_tokens: 0, # Embeddings don't generate tokens
          response_metadata: {
            model: result[:model],
            embedding_dimensions: result[:embedding]&.length
          },
          latency_ms: result[:latency_ms]
        )

        {
          embedding: result[:embedding],
          model: result[:model],
          provider: selected_provider,
          dimensions: result[:embedding]&.length,
          request_id: ai_request.id
        }
      rescue StandardError => e
        record_failure(ai_request, e.message)
        raise
      end
    end

    # Generate embedding for a product
    def generate_product_embedding(product)
      text = build_product_text(product)
      result = generate(text: text)

      product.update!(
        embedding: result[:embedding],
        embedding_model: result[:model],
        embedding_generated_at: Time.current
      )

      result
    end

    # Generate embedding for user context
    def generate_user_context_embedding(user_context)
      text = build_user_context_text(user_context)
      result = generate(text: text)

      user_context.update!(
        embedding: result[:embedding],
        embedding_model: result[:model],
        embedding_generated_at: Time.current
      )

      result
    end

    # Generate embedding for purchase profile
    def generate_purchase_profile_embedding(purchase_profile)
      text = build_purchase_profile_text(purchase_profile)
      result = generate(text: text)

      purchase_profile.update!(
        embedding: result[:embedding],
        embedding_model: result[:model],
        embedding_generated_at: Time.current
      )

      result
    end

    # Batch generate embeddings (more efficient)
    def generate_batch(items, type:)
      results = []
      errors = []

      items.each do |item|
        begin
          result = case type
                   when :product
                     generate_product_embedding(item)
                   when :user_context
                     generate_user_context_embedding(item)
                   when :purchase_profile
                     generate_purchase_profile_embedding(item)
                   else
                     raise "Unknown type: #{type}"
                   end

          results << { item: item, result: result }
        rescue StandardError => e
          errors << { item: item, error: e.message }
          Rails.logger.error "Embedding generation failed for #{type} #{item.id}: #{e.message}"
        end
      end

      {
        results: results,
        errors: errors,
        success_count: results.count,
        error_count: errors.count
      }
    end

    private

    def embedding_model_name(selected_provider)
      case selected_provider
      when :openai
        OPENAI_CONFIG[:embedding_model]
      when :ollama
        OLLAMA_CONFIG[:embedding_model]
      end
    end

    def build_product_text(product)
      parts = [
        "Product: #{product.name}",
        "SKU: #{product.sku}",
        "Price: #{product.price.format}",
        "Description: #{product.description}"
      ]

      parts << "Category: #{product.metadata['category']}" if product.metadata["category"]
      parts << "Tags: #{product.metadata['tags'].join(', ')}" if product.metadata["tags"]

      parts.join("\n")
    end

    def build_user_context_text(user_context)
      demographics = user_context.demographics || {}

      parts = []
      parts << "Age: #{demographics['age']}" if demographics["age"]
      parts << "Gender: #{demographics['gender']}" if demographics["gender"]
      parts << "Location: #{demographics['location']}" if demographics["location"]
      parts << "Interests: #{demographics['interests'].join(', ')}" if demographics["interests"]
      parts << "Preferences: #{demographics['preferences']}" if demographics["preferences"]

      parts.join("\n")
    end

    def build_purchase_profile_text(purchase_profile)
      parts = [
        "Order Count: #{purchase_profile.order_count}",
        "Average Order Value: $#{purchase_profile.avg_order_value_cents / 100.0}",
        "Favorite Categories: #{purchase_profile.favorite_categories.join(', ')}",
        "Purchase Frequency: Every #{purchase_profile.preferred_frequency_days} days"
      ]

      parts.join("\n")
    end
  end
end
