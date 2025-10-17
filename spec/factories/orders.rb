FactoryBot.define do
  factory :order do
    client { nil }
    user { nil }
    external_order_id { "MyString" }
    ordered_at { "2025-10-17 13:50:55" }
    total_cents { 1 }
    currency { "MyString" }
    raw_payload { "" }
  end
end
