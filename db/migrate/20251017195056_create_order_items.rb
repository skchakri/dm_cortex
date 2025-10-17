class CreateOrderItems < ActiveRecord::Migration[8.0]
  def change
    create_table :order_items, id: :uuid do |t|
      t.references :order, null: false, foreign_key: true, type: :uuid
      t.references :product, polymorphic: true, null: false, type: :uuid
      t.string :name
      t.string :sku
      t.integer :quantity
      t.integer :unit_price_cents
      t.jsonb :metadata

      t.timestamps
    end
  end
end
