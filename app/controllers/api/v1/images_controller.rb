# frozen_string_literal: true

module Api
  module V1
    class ImagesController < BaseController
      # POST /api/v1/images/generate
      # Generate image using AI (OpenAI DALL-E)
      #
      # Parameters:
      #   - prompt (required): Description of the image to generate
      #   - size (optional): Image size (1024x1024, 1792x1024, 1024x1792)
      #   - quality (optional): Image quality (standard, hd)
      #   - style (optional): Image style (vivid, natural)
      #   - context (optional): Additional context (style, setting, mood)
      #   - count (optional): Number of variations to generate (1-10)
      def generate
        prompt = params.require(:prompt)
        size = params[:size] || "1024x1024"
        quality = params[:quality] || "standard"
        style = params[:style] || "vivid"
        context = params[:context] || {}
        count = params[:count]&.to_i

        generator = Ai::ImageGenerator.new(
          client: current_client,
          user: current_user
        )

        result = if count && count > 1
                   generator.generate_variations(
                     prompt: prompt,
                     count: count,
                     size: size,
                     quality: quality,
                     style: style,
                     context: context
                   )
                 else
                   generator.generate(
                     prompt: prompt,
                     size: size,
                     quality: quality,
                     style: style,
                     context: context
                   )
                 end

        render_success(
          result,
          meta: {
            image_quota_remaining: current_client.image_quota_remaining,
            provider: "openai"
          }
        )
      rescue StandardError => e
        Rails.logger.error "Image generation failed: #{e.message}"
        Rails.logger.error e.backtrace.join("\n")
        render_error("Image generation failed: #{e.message}")
      end
    end
  end
end
