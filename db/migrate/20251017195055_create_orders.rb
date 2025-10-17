class CreateOrders < ActiveRecord::Migration[8.0]
  def change
    create_table :orders, id: :uuid do |t|
      t.references :client, null: false, foreign_key: true, type: :uuid
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.string :external_order_id
      t.datetime :ordered_at
      t.integer :total_cents
      t.string :currency
      t.jsonb :raw_payload

      t.timestamps
    end
  end
end
