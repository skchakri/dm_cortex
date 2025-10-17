class CreateCountries < ActiveRecord::Migration[8.0]
  def change
    create_table :countries, id: false, primary_key: :iso_code do |t|
      t.string :iso_code, null: false, limit: 2, primary_key: true
      t.string :name, null: false
      t.string :currency_iso, null: false, limit: 3
      t.string :default_locale
      t.string :region
      t.jsonb :metadata, default: {}

      t.timestamps
    end

    add_index :countries, :iso_code, unique: true
    add_index :countries, :currency_iso
    add_index :countries, :region
  end
end
