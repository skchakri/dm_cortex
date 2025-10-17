# frozen_string_literal: true

# Ollama Configuration for Local AI Models
# Requires OLLAMA_URL environment variable (default: http://localhost:11434)

OLLAMA_CONFIG = {
  base_url: ENV.fetch("OLLAMA_URL", "http://localhost:11434"),
  text_model: ENV.fetch("OLLAMA_TEXT_MODEL", "qwen2.5:14b"),
  embedding_model: ENV.fetch("OLLAMA_EMBEDDING_MODEL", "nomic-embed-text"),
  timeout: ENV.fetch("OLLAMA_TIMEOUT", 180).to_i, # 3 minutes for local models
  max_retries: ENV.fetch("OLLAMA_MAX_RETRIES", 3).to_i
}.freeze

# Test Ollama connectivity at startup (non-blocking)
if Rails.env.development? || Rails.env.production?
  Thread.new do
    begin
      require "net/http"
      uri = URI("#{OLLAMA_CONFIG[:base_url]}/api/tags")
      response = Net::HTTP.get_response(uri)

      if response.is_a?(Net::HTTPSuccess)
        Rails.logger.info "Ollama connected successfully at #{OLLAMA_CONFIG[:base_url]}"
      else
        Rails.logger.warn "Ollama returned status #{response.code} - check if service is running"
      end
    rescue StandardError => e
      Rails.logger.warn "Could not connect to Ollama at #{OLLAMA_CONFIG[:base_url]}: #{e.message}"
      Rails.logger.warn "Ollama features will be unavailable until service is started"
    end
  end
end
