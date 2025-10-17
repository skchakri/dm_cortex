class EnablePostgresExtensions < ActiveRecord::Migration[8.0]
  def change
    # Enable UUID generation
    enable_extension "uuid-ossp" unless extension_enabled?("uuid-ossp")

    # Enable pgvector for AI embeddings (extension name is "vector")
    enable_extension "vector" unless extension_enabled?("vector")

    # Enable case-insensitive text for emails
    enable_extension "citext" unless extension_enabled?("citext")
  end
end
