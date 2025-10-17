class CreatePurchaseProfiles < ActiveRecord::Migration[8.0]
  def change
    create_table :purchase_profiles, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid, index: { unique: true }
      t.integer :order_count, default: 0
      t.datetime :last_order_at
      t.integer :avg_order_value_cents, default: 0
      t.jsonb :favorite_categories, default: []
      t.integer :preferred_frequency_days
      t.jsonb :metadata, default: {}
      t.vector :embedding, limit: 1536
      t.string :embedding_model
      t.datetime :embedding_generated_at

      t.timestamps
    end

    add_index :purchase_profiles, :embedding, using: :ivfflat, opclass: :vector_cosine_ops
    add_index :purchase_profiles, :last_order_at
  end
end
