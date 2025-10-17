class CreateTokenUsages < ActiveRecord::Migration[8.0]
  def change
    create_table :token_usages, id: :uuid do |t|
      t.references :client, null: false, foreign_key: true, type: :uuid
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.datetime :period_start
      t.datetime :period_end
      t.integer :prompt_tokens
      t.integer :completion_tokens
      t.integer :image_generations
      t.text :notes

      t.timestamps
    end
  end
end
