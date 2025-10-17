class CreatePurchaseProfiles < ActiveRecord::Migration[8.0]
  def change
    create_table :purchase_profiles, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.integer :order_count
      t.datetime :last_order_at
      t.integer :avg_order_value_cents
      t.jsonb :favorite_categories
      t.integer :preferred_frequency_days
      t.jsonb :metadata
      t.string :embedding_model

      t.timestamps
    end
  end
end
