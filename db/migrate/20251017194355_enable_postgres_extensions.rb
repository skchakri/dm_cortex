class EnablePostgresExtensions < ActiveRecord::Migration[8.0]
  def change
    # Enable UUID generation
    enable_extension "uuid-ossp" unless extension_enabled?("uuid-ossp")

    # Enable pgvector for AI embeddings
    enable_extension "pgvector" unless extension_enabled?("pgvector")

    # Enable case-insensitive text for emails
    enable_extension "citext" unless extension_enabled?("citext")
  end
end
