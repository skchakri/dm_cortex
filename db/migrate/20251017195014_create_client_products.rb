class CreateClientProducts < ActiveRecord::Migration[8.0]
  def change
    create_table :client_products, id: :uuid do |t|
      t.references :client, null: false, foreign_key: true, type: :uuid
      t.references :client_market, null: false, foreign_key: true, type: :uuid
      t.string :sku, null: false
      t.string :name, null: false
      t.text :description
      t.integer :price_cents, default: 0
      t.string :price_currency, default: "USD"
      t.jsonb :metadata, default: {}
      t.vector :embedding, limit: 1536  # OpenAI ada-002 embedding size
      t.string :embedding_model
      t.datetime :embedding_generated_at

      t.timestamps
    end

    add_index :client_products, [:client_id, :sku], unique: true
    add_index :client_products, :client_market_id
    add_index :client_products, :embedding, using: :ivfflat, opclass: :vector_cosine_ops
  end
end
