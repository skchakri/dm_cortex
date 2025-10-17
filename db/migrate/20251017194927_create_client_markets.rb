class CreateClientMarkets < ActiveRecord::Migration[8.0]
  def change
    create_table :client_markets, id: :uuid do |t|
      t.references :client, null: false, foreign_key: true, type: :uuid
      t.string :market_id, null: false
      t.string :name, null: false
      t.string :country_iso, null: false, limit: 2

      t.timestamps
    end

    add_index :client_markets, [:client_id, :market_id], unique: true
    add_index :client_markets, :country_iso
    add_foreign_key :client_markets, :countries, column: :country_iso, primary_key: :iso_code
  end
end
