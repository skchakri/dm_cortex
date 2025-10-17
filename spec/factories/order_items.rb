FactoryBot.define do
  factory :order_item do
    order { nil }
    product { nil }
    name { "MyString" }
    sku { "MyString" }
    quantity { 1 }
    unit_price_cents { 1 }
    metadata { "" }
  end
end
