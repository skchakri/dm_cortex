# frozen_string_literal: true

module ClientPortal
  class ApiDocsController < BaseController
    def index
      @user = current_user
      @client = current_client

      # API base URL (adjust for production)
      @api_base_url = request.base_url

      # Sample bearer token (masked)
      @sample_token = current_user.api_token_digest.present? ? "#{current_user.api_token_digest[0..8]}..." : "your_bearer_token_here"

      # Define all available API endpoints
      @endpoints = [
        {
          category: "Text Generation",
          endpoints: [
            {
              name: "Generate Text",
              method: "POST",
              path: "/api/v1/text/generate",
              description: "Generate text using AI models",
              request_body: {
                prompt: "Write a product description for wireless headphones",
                model: "gpt-4o-mini",
                max_tokens: 500,
                temperature: 0.7
              },
              response_example: {
                id: "req_abc123",
                status: "completed",
                text: "Premium wireless headphones with active noise cancellation...",
                model: "gpt-4o-mini",
                tokens_used: 156,
                created_at: "2024-01-15T10:30:00Z"
              }
            },
            {
              name: "Chat Completion",
              method: "POST",
              path: "/api/v1/chat/completions",
              description: "Multi-turn conversation with AI",
              request_body: {
                messages: [
                  { role: "system", content: "You are a helpful assistant" },
                  { role: "user", content: "What are the benefits of our product?" }
                ],
                model: "gpt-4o",
                max_tokens: 300
              },
              response_example: {
                id: "chat_xyz789",
                choices: [
                  {
                    message: {
                      role: "assistant",
                      content: "The main benefits include..."
                    }
                  }
                ],
                usage: {
                  prompt_tokens: 45,
                  completion_tokens: 120,
                  total_tokens: 165
                }
              }
            }
          ]
        },
        {
          category: "Product Recommendations",
          endpoints: [
            {
              name: "Get Recommendations",
              method: "POST",
              path: "/api/v1/recommendations",
              description: "Get AI-powered product recommendations for a user",
              request_body: {
                user_id: "user_123",
                context: "browsing_history",
                limit: 10
              },
              response_example: {
                user_id: "user_123",
                recommendations: [
                  {
                    product_id: "prod_001",
                    sku: "WH-1000XM5",
                    name: "Premium Wireless Headphones",
                    score: 0.95,
                    reason: "Based on your recent audio product searches"
                  },
                  {
                    product_id: "prod_002",
                    sku: "BUDS-PRO",
                    name: "Wireless Earbuds Pro",
                    score: 0.87,
                    reason: "Customers who viewed headphones also liked this"
                  }
                ],
                total: 10
              }
            }
          ]
        },
        {
          category: "Embeddings",
          endpoints: [
            {
              name: "Create Embedding",
              method: "POST",
              path: "/api/v1/embeddings",
              description: "Generate vector embeddings for text",
              request_body: {
                input: "Wireless headphones with noise cancellation",
                model: "text-embedding-3-small"
              },
              response_example: {
                object: "list",
                data: [
                  {
                    object: "embedding",
                    embedding: [0.0023, -0.0012, 0.0045, "..."],
                    index: 0
                  }
                ],
                usage: {
                  prompt_tokens: 8,
                  total_tokens: 8
                }
              }
            }
          ]
        },
        {
          category: "Image Generation",
          endpoints: [
            {
              name: "Generate Image",
              method: "POST",
              path: "/api/v1/images/generate",
              description: "Generate images using DALL-E",
              request_body: {
                prompt: "A modern minimalist product photo of wireless headphones",
                size: "1024x1024",
                quality: "standard",
                n: 1
              },
              response_example: {
                created: 1704975600,
                data: [
                  {
                    url: "https://example.com/generated-image.png",
                    revised_prompt: "A sleek, modern minimalist product photograph..."
                  }
                ]
              }
            }
          ]
        },
        {
          category: "Usage & Analytics",
          endpoints: [
            {
              name: "Get Usage Stats",
              method: "GET",
              path: "/api/v1/usage",
              description: "Retrieve your current API usage statistics",
              request_body: nil,
              response_example: {
                period: "2024-01",
                tokens_used: 125430,
                tokens_remaining: 874570,
                requests_count: 456,
                images_generated: 12,
                quota: {
                  monthly_limit: 1000000,
                  reset_date: "2024-02-01"
                }
              }
            }
          ]
        }
      ]
    end
  end
end
