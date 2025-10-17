FactoryBot.define do
  factory :purchase_profile do
    user { nil }
    order_count { 1 }
    last_order_at { "2025-10-17 13:50:49" }
    avg_order_value_cents { 1 }
    favorite_categories { "" }
    preferred_frequency_days { 1 }
    metadata { "" }
    embedding_model { "MyString" }
  end
end
