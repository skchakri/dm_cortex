FactoryBot.define do
  factory :client_product do
    client { nil }
    client_market { nil }
    sku { "MyString" }
    name { "MyString" }
    description { "MyText" }
    price_cents { 1 }
    price_currency { "MyString" }
    metadata { "" }
    embedding_model { "MyString" }
  end
end
