FactoryBot.define do
  factory :client do
    name { "MyString" }
    business_type { "MyString" }
    time_zone { "MyString" }
    email { "" }
    slug { "MyString" }
    status { "MyString" }
    default_model { "MyString" }
    monthly_token_quota { 1 }
    image_quota { 1 }
  end
end
