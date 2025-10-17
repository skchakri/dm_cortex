class CreateClients < ActiveRecord::Migration[8.0]
  def change
    create_table :clients, id: :uuid do |t|
      t.string :name, null: false
      t.string :business_type
      t.string :time_zone, default: "UTC"
      t.citext :email, null: false
      t.string :slug, null: false
      t.string :status, default: "active", null: false
      t.string :default_model, default: "gpt-4o-mini"
      t.integer :monthly_token_quota, default: 1000000
      t.integer :image_quota, default: 100

      t.timestamps
    end

    add_index :clients, :slug, unique: true
    add_index :clients, :email, unique: true
    add_index :clients, :status
  end
end
