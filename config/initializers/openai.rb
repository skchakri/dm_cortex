# frozen_string_literal: true

# OpenAI Configuration
# Requires OPENAI_API_KEY environment variable

if ENV["OPENAI_API_KEY"].present?
  OpenAI.configure do |config|
    config.access_token = ENV["OPENAI_API_KEY"]
    config.request_timeout = 120 # 2 minutes
    config.log_errors = Rails.env.development?
  end

  Rails.logger.info "OpenAI configured successfully"
else
  Rails.logger.warn "OPENAI_API_KEY not set - OpenAI services will not be available"
end

# Default models configuration
OPENAI_CONFIG = {
  text_model: ENV.fetch("OPENAI_TEXT_MODEL", "gpt-4o-mini"),
  embedding_model: ENV.fetch("OPENAI_EMBEDDING_MODEL", "text-embedding-3-small"),
  image_model: ENV.fetch("OPENAI_IMAGE_MODEL", "dall-e-3"),
  max_tokens: ENV.fetch("OPENAI_MAX_TOKENS", 4000).to_i,
  temperature: ENV.fetch("OPENAI_TEMPERATURE", 0.7).to_f
}.freeze
