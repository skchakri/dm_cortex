class CreateOrders < ActiveRecord::Migration[8.0]
  def change
    create_table :orders, id: :uuid do |t|
      t.references :client, null: false, foreign_key: true, type: :uuid
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.string :external_order_id
      t.datetime :ordered_at, null: false
      t.integer :total_cents, default: 0
      t.string :currency, default: "USD"
      t.jsonb :raw_payload, default: {}

      t.timestamps
    end

    add_index :orders, [:client_id, :external_order_id], unique: true
    add_index :orders, :user_id
    add_index :orders, :ordered_at
  end
end
