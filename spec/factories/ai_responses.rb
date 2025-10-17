FactoryBot.define do
  factory :ai_response do
    ai_request { nil }
    output_tokens { 1 }
    response_metadata { "" }
    error_details { "MyText" }
    latency_ms { 1 }
  end
end
