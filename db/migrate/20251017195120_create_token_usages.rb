class CreateTokenUsages < ActiveRecord::Migration[8.0]
  def change
    create_table :token_usages, id: :uuid do |t|
      t.references :client, null: false, foreign_key: true, type: :uuid
      t.references :user, null: true, foreign_key: true, type: :uuid
      t.datetime :period_start, null: false
      t.datetime :period_end, null: false
      t.integer :prompt_tokens, default: 0
      t.integer :completion_tokens, default: 0
      t.integer :image_generations, default: 0
      t.text :notes

      t.timestamps
    end

    add_index :token_usages, :client_id
    add_index :token_usages, :user_id
    add_index :token_usages, :period_start
    add_index :token_usages, [:client_id, :period_start]
  end
end
