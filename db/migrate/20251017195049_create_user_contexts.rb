class CreateUserContexts < ActiveRecord::Migration[8.0]
  def change
    create_table :user_contexts, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.jsonb :demographics
      t.string :embedding_model

      t.timestamps
    end
  end
end
