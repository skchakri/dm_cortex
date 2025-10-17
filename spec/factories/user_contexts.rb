FactoryBot.define do
  factory :user_context do
    user { nil }
    demographics { "" }
    embedding_model { "MyString" }
  end
end
