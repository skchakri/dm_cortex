# DM Cortex - Multi-Tenant AI Platform

A comprehensive Rails 8 platform for serving AI-powered text and image content to client organizations. Built with multi-tenancy, pgvector embeddings, and support for both OpenAI and local Ollama models.

## Overview

DM Cortex enables organizations to:
- Generate AI-powered content (text, translations, images)
- Manage products with semantic embeddings for recommendations
- Track user contexts and purchase histories
- Provide personalized product recommendations
- Monitor AI usage with quotas and rate limiting
- Access via authenticated web console or API

## Tech Stack

- **Framework**: Rails 8.0.3
- **Ruby**: 3.3.0
- **Database**: PostgreSQL 17 with pgvector extension
- **Cache/Jobs**: Redis + Sidekiq
- **Authentication**: Devise with role-based access (admin, client, user)
- **Authorization**: Pundit policies
- **AI Providers**: OpenAI + Ollama (local)
- **Frontend**: Tailwind CSS 4, Flowbite, Hotwire (Turbo + Stimulus)
- **Testing**: RSpec, FactoryBot, Capybara
- **Security**: Rack::Attack rate limiting, Lockbox encryption

## Prerequisites

- Docker and Docker Compose
- Git

## Quick Start

### 1. Clone and Setup

```bash
git clone <repository-url>
cd dm_cortex
cp .env.example .env
```

### 2. Configure Environment

Edit `.env` and set your API keys:

```bash
OPENAI_API_KEY=your_openai_key_here
LOCKBOX_MASTER_KEY=$(bin/rails db:encryption:init | grep "active_record_encryption:" -A 2 | grep "primary_key:" | cut -d ":" -f 2 | xargs)
```

### 3. Start Services

```bash
# Start all services (PostgreSQL, Redis, Ollama, Mailcatcher, Web, Worker)
docker-compose up -d

# Create and migrate database
docker-compose exec web bin/rails db:create db:migrate

# Seed sample data
docker-compose exec web bin/rails db:seed

# Pull Ollama models (optional, for local AI)
docker-compose exec ollama ollama pull llama3.2:latest
docker-compose exec ollama ollama pull llama3.2-vision:latest
```

### 4. Start the Application

```bash
# Option 1: Start normally
bin/rails server -p 5000

# Option 2: Start with Tailwind CSS watcher
bin/dev

# Option 3: Start with debugging enabled (port 5001)
bin/dev-debug
```

### 5. Access the Application

- **Web Console**: http://localhost:5000
- **Debug Server**: localhost:5001 (when using bin/dev-debug)
- **Mailcatcher**: http://localhost:1080 (if running)
- **Ollama API**: http://localhost:11434

## Architecture

### Multi-Tenancy

The platform enforces tenant isolation at the database level:
- Each `Client` represents a tenant organization
- All user data is scoped to their `client_id`
- Admin users (role: admin) have cross-client access
- Client admins (role: client) manage their organization
- Regular users (role: user) access via API only

### Domain Models

#### Core Entities
- **Client**: Tenant organizations with quota management
- **User**: Authentication with Devise, role-based access
- **Country**: ISO country codes with currency info
- **ClientMarket**: Client-specific markets linked to countries
- **ClientProduct**: Products with pgvector embeddings for similarity search

#### AI & Embeddings
- **AiRequest/AiResponse**: Track all AI operations with token usage
- **TokenUsage**: Aggregate usage metrics per client/user
- **EmbeddingsJob**: Background job queue for generating vectors
- **UserContext**: User demographics with embeddings
- **PurchaseProfile**: Order history with behavioral embeddings

#### Orders
- **Order**: Customer orders with external ID tracking
- **OrderItem**: Line items with polymorphic product references

### API Authentication

Three authentication methods:

1. **Session (Web Console)**: Cookie-based via Devise
2. **JWT Tokens (API)**: For user-specific API access
3. **API Keys (Server-to-Server)**: SHA256-hashed tokens per client

```ruby
# API request example
curl -H "Authorization: Bearer YOUR_API_TOKEN" \
     -H "X-Client-ID: client-uuid" \
     http://localhost:5000/api/v1/content/generate
```

## Development

### Running Tests

```bash
# Run full test suite
docker-compose exec web bundle exec rspec

# Run specific test file
docker-compose exec web bundle exec rspec spec/models/client_spec.rb

# System tests with Selenium
docker-compose exec web bundle exec rspec spec/system
```

### Database Console

```bash
# Rails console
docker-compose exec web bin/rails console

# PostgreSQL console
docker-compose exec postgres psql -U postgres -d dm_cortex_development
```

### Background Jobs

```bash
# Monitor Sidekiq
docker-compose logs -f worker

# Sidekiq web UI (add route in development)
# mount Sidekiq::Web => '/sidekiq'
```

### Debugging

Start the server with debugging enabled:

```bash
bin/dev-debug
```

This starts Rails on port 5000 and opens a debug server on port 5001.

**Connect to debugger:**
```bash
# From another terminal
rdbg -A localhost:5001
```

**Or add breakpoints in code:**
```ruby
# In your code
require 'debug'
debugger  # Execution will pause here
```

## Key Features

### 1. AI Content Generation

```ruby
# Text generation
Ai::TextGenerator.new(client, user).generate(
  prompt: "Write a product description",
  context: { product: product.name }
)

# Translation
Ai::Translator.new(client, user).translate(
  text: "Hello world",
  target_markets: ["en-US", "es-MX", "fr-FR"]
)

# Image generation
Ai::ImageGenerator.new(client, user).generate(
  prompt: "Product photography of blue sneakers",
  size: "1024x1024"
)
```

### 2. Embeddings & Similarity Search

```ruby
# Generate product embedding
GenerateEmbeddingJob.perform_async("ClientProduct", product.id)

# Find similar products
product.nearest_products(limit: 10)
product.similar_products(threshold: 0.85)

# Semantic search across products
ClientProduct.nearest_neighbors(
  :embedding,
  query_vector,
  distance: "cosine"
).limit(20)
```

### 3. Recommendations

```ruby
# Reorder predictions
RecommendationEngine.new(user).reorder_candidates(limit: 10)

# Complementary products
RecommendationEngine.new(user).complementary_products(
  based_on: recent_order
)

# Natural language query
RecommendationEngine.new(user).search(
  query: "winter gift for girlfriend under $100"
)
```

### 4. Quota Management

```ruby
# Check remaining quota
client.token_quota_remaining  # => 950000
user.token_quota_remaining    # => Inherits from client or own limit

# Track usage
TokenUsage.record_for(
  client: client,
  user: user,
  prompt_tokens: 150,
  completion_tokens: 300
)
```

## API Endpoints (Planned)

```
POST   /api/v1/content/generate           # Generate text content
POST   /api/v1/content/multi_language     # Translate to multiple markets
POST   /api/v1/images/generate            # Generate AI images
POST   /api/v1/orders/ingest              # Bulk order import
GET    /api/v1/recommendations/reorder    # Reorder predictions
GET    /api/v1/recommendations/query      # NL product search
GET    /api/v1/reports/usage              # Usage analytics
POST   /api/v1/context/update             # Update user/product context
```

## Configuration

### AI Providers

#### OpenAI
```ruby
# config/initializers/openai.rb
OpenAI.configure do |config|
  config.access_token = Rails.application.credentials.dig(:openai, :api_key)
  config.request_timeout = 120
end
```

#### Ollama (Local)
```bash
# Pull models
ollama pull llama3.2
ollama pull mistral

# Configure endpoint
OLLAMA_URL=http://localhost:11434
```

### Rate Limiting

Configure in [config/initializers/rack_attack.rb](config/initializers/rack_attack.rb):

```ruby
Rack::Attack.throttle("api/ip", limit: 100, period: 60) do |req|
  req.ip if req.path.start_with?('/api')
end

Rack::Attack.throttle("api/client", limit: 1000, period: 3600) do |req|
  req.env['HTTP_X_CLIENT_ID'] if req.path.start_with?('/api')
end
```

## Deployment

### Production Docker

```bash
# Build production image
docker build -f Dockerfile -t dm_cortex:latest .

# Run with docker-compose.prod.yml
docker-compose -f docker-compose.prod.yml up -d

# Run migrations
docker-compose -f docker-compose.prod.yml exec web bin/rails db:migrate
```

### Environment Variables (Production)

```bash
DATABASE_URL=postgresql://user:pass@host:5432/dm_cortex_production
REDIS_URL=redis://host:6379/0
OPENAI_API_KEY=sk-...
LOCKBOX_MASTER_KEY=...
SECRET_KEY_BASE=...
RAILS_ENV=production
```

## Project Structure

```
dm_cortex/
├── app/
│   ├── controllers/
│   │   ├── api/v1/           # API endpoints
│   │   ├── admin/            # Admin console
│   │   └── clients/          # Client portal
│   ├── models/
│   │   ├── concerns/         # Shared model logic
│   │   └── *.rb              # Domain models
│   ├── services/
│   │   └── ai/               # AI service layer
│   ├── jobs/                 # Sidekiq background jobs
│   ├── policies/             # Pundit authorization
│   └── views/
├── config/
│   ├── initializers/         # Rails initializers
│   └── locales/              # I18n translations
├── db/
│   ├── migrate/              # Database migrations
│   └── seeds.rb              # Sample data
├── docker/
│   └── postgres/             # PostgreSQL init scripts
├── spec/                     # RSpec tests
├── docker-compose.yml        # Development services
└── Dockerfile.dev            # Development container
```

## Troubleshooting

### Database Connection Issues

```bash
# Check PostgreSQL is running
docker-compose ps postgres

# Check logs
docker-compose logs postgres

# Restart PostgreSQL
docker-compose restart postgres
```

### Ollama Models Not Loading

```bash
# Check Ollama status
curl http://localhost:11434/api/tags

# Pull models manually
docker-compose exec ollama ollama pull llama3.2
```

### Redis Connection Issues

```bash
# Test Redis
docker-compose exec redis redis-cli ping
# Should return: PONG
```

## Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

### Code Standards

- Follow RuboCop rules (`.rubocop.yml`)
- Write tests for new features
- Run `bundle exec brakeman` for security checks
- Maintain test coverage > 80%

## License

[Add your license here]

## Support

For issues and questions:
- GitHub Issues: [repository-url]/issues
- Email: [contact-email]

---

**Built with Rails 8 + pgvector + OpenAI + Ollama**
