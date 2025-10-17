FactoryBot.define do
  factory :token_usage do
    client { nil }
    user { nil }
    period_start { "2025-10-17 13:51:20" }
    period_end { "2025-10-17 13:51:20" }
    prompt_tokens { 1 }
    completion_tokens { 1 }
    image_generations { 1 }
    notes { "MyText" }
  end
end
