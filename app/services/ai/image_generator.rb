# frozen_string_literal: true

module Ai
  class ImageGenerator < BaseService
    # Generate image using AI
    def generate(prompt:, size: "1024x1024", quality: "standard", style: "vivid", context: {})
      # Image generation only supported by OpenAI for now
      unless provider == :openai
        raise "Image generation only supported with OpenAI provider"
      end

      # Check image quota
      if client.image_quota_remaining <= 0
        raise BaseService::QuotaExceededError, "Client has reached image generation quota"
      end

      # Enhance prompt with context
      enhanced_prompt = build_prompt_with_context(prompt, context)

      ai_request = create_ai_request(
        request_type: :image_generation,
        model_name: OPENAI_CONFIG[:image_model],
        payload_summary: enhanced_prompt.truncate(200)
      )

      begin
        result = OpenaiClient.generate_image(
          prompt: enhanced_prompt,
          size: size,
          quality: quality,
          style: style
        )

        # Download and store image
        image_data = download_image(result[:url])
        stored_image = store_image(image_data, ai_request.id)

        record_success(
          ai_request,
          output_tokens: 0, # Images don't use tokens
          response_metadata: {
            model: result[:model],
            size: size,
            quality: quality,
            style: style,
            revised_prompt: result[:revised_prompt],
            original_url: result[:url],
            stored_path: stored_image[:path]
          },
          latency_ms: result[:latency_ms]
        )

        {
          url: stored_image[:url],
          path: stored_image[:path],
          revised_prompt: result[:revised_prompt],
          size: size,
          model: result[:model],
          provider: provider,
          request_id: ai_request.id
        }
      rescue StandardError => e
        record_failure(ai_request, e.message)
        raise
      end
    end

    # Generate multiple variations
    def generate_variations(prompt:, count: 3, **options)
      results = []
      errors = []

      count.times do |i|
        begin
          variation_prompt = "#{prompt} (variation #{i + 1})"
          result = generate(prompt: variation_prompt, **options)
          results << result
        rescue StandardError => e
          errors << { index: i, error: e.message }
          Rails.logger.error "Image variation #{i} failed: #{e.message}"
        end
      end

      {
        images: results,
        errors: errors,
        success_count: results.count,
        error_count: errors.count
      }
    end

    private

    def build_prompt_with_context(prompt, context)
      return prompt if context.empty?

      context_parts = []
      context_parts << "Style: #{context[:style]}" if context[:style]
      context_parts << "Setting: #{context[:setting]}" if context[:setting]
      context_parts << "Mood: #{context[:mood]}" if context[:mood]

      return prompt if context_parts.empty?

      "#{prompt}. #{context_parts.join(', ')}"
    end

    def download_image(url)
      require "open-uri"

      URI.open(url) do |file|
        file.read
      end
    rescue StandardError => e
      raise "Failed to download image: #{e.message}"
    end

    def store_image(image_data, request_id)
      # Store using Active Storage
      filename = "ai_image_#{request_id}_#{Time.current.to_i}.png"
      storage_path = Rails.root.join("storage", "ai_images", filename)

      FileUtils.mkdir_p(File.dirname(storage_path))
      File.write(storage_path, image_data, mode: "wb")

      {
        path: storage_path.to_s,
        url: "/storage/ai_images/#{filename}", # Update based on your storage setup
        filename: filename
      }
    rescue StandardError => e
      Rails.logger.error "Failed to store image: #{e.message}"
      { path: nil, url: nil, filename: nil, error: e.message }
    end
  end
end
