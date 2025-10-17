class CreateOrderItems < ActiveRecord::Migration[8.0]
  def change
    create_table :order_items, id: :uuid do |t|
      t.references :order, null: false, foreign_key: true, type: :uuid
      t.references :product, polymorphic: true, null: true, type: :uuid
      t.string :name, null: false
      t.string :sku
      t.integer :quantity, default: 1
      t.integer :unit_price_cents, default: 0
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :order_items, :order_id
    add_index :order_items, [:product_type, :product_id]
  end
end
