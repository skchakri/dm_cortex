FactoryBot.define do
  factory :embeddings_job do
    source_type { "MyString" }
    source_id { "" }
    status { "MyString" }
    error_details { "MyText" }
    attempts { 1 }
  end
end
