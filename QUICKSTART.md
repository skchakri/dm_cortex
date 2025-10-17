# DM Cortex - Quick Start Guide

## Your Application is Ready! 🎉

The DM Cortex platform is **fully operational** and running on your local machine.

## Current Status

✅ **Rails Server**: Running on http://localhost:5000
✅ **PostgreSQL**: Connected with pgvector extension
✅ **Redis**: Running on localhost:6379
✅ **Ollama**: Available at http://localhost:11434
✅ **Database**: Migrated with all 13 models
✅ **Test Data**: Admin and sample client user created

## Access URLs

- **Application**: http://localhost:5000
- **Debug Server**: localhost:5001 (when using `bin/dev-debug`)
- **Ollama API**: http://localhost:11434

## Test Credentials

### Admin User
```
Email: admin@dmcortex.com
Password: password123
```

### Client User (Acme Corporation)
```
Email: user@acme.com
Password: password123
```

## Quick Commands

### Start/Stop Server

```bash
# Start normally (port 5000)
bin/rails server -p 5000

# Start with Tailwind CSS watcher
bin/dev

# Start with debugging enabled
bin/dev-debug

# Stop server
pkill -f 'rails server'
```

### Database

```bash
# Rails console
bin/rails console

# Run migrations
bin/rails db:migrate

# Reset database
bin/rails db:reset

# Create seed data
bin/rails db:seed
```

### Testing

```bash
# Run all tests
bundle exec rspec

# Run specific test
bundle exec rspec spec/models/client_spec.rb

# Run with coverage
COVERAGE=true bundle exec rspec
```

### Sidekiq (Background Jobs)

```bash
# Start Sidekiq worker
bundle exec sidekiq

# With specific queues
bundle exec sidekiq -q default,embeddings,ai_generation
```

## Test the Application

### 1. Check Rails Console

```bash
bin/rails console
```

```ruby
# Verify models
Client.count  # => 1
User.count    # => 2

# Get the test client
client = Client.first
client.name   # => "Acme Corporation"

# Get the admin user
admin = User.find_by(email: 'admin@dmcortex.com')
admin.admin_role?  # => true

# Get the client user
user = User.find_by(email: 'user@acme.com')
user.client_name  # => "Acme Corporation"
```

### 2. Test Ollama Connection

```bash
# Check Ollama is running
curl http://localhost:11434/api/tags

# List available models
curl http://localhost:11434/api/tags | jq '.models[].name'
```

### 3. Test PostgreSQL Extensions

```bash
bin/rails runner "
puts 'Testing PostgreSQL extensions...'
ActiveRecord::Base.connection.execute('SELECT version FROM pg_available_extensions WHERE name IN (\'vector\', \'citext\', \'uuid-ossp\')').each do |row|
  puts row
end
"
```

## Next Development Steps

### 1. Create More Models (if needed)

```bash
bin/rails generate model Template client:references name:string content:text
bin/rails db:migrate
```

### 2. Add API Controllers

```bash
bin/rails generate controller Api::V1::Content
```

### 3. Add Background Jobs

```bash
bin/rails generate job GenerateEmbedding
```

### 4. Add Policies

```bash
# Create policy for Client model
bin/rails generate pundit:policy Client
```

## Available Services

### PostgreSQL (Existing Container)
- **Host**: localhost
- **Port**: 5432
- **User**: root
- **Password**: password
- **Database**: dm_cortex_development

### Redis (Existing Container)
- **Host**: localhost
- **Port**: 6379

### Ollama (Existing Container)
- **Host**: localhost
- **Port**: 11434
- **Models**: qwen2.5:14b, nomic-embed-text

## Troubleshooting

### Port Already in Use

```bash
# Find process using port 5000
lsof -i:5000

# Kill process
kill -9 <PID>
```

### Database Connection Issues

```bash
# Check PostgreSQL is running
docker ps | grep postgres

# Restart PostgreSQL container
docker restart postgres
```

### Redis Connection Issues

```bash
# Check Redis is running
docker ps | grep redis

# Test Redis connection
redis-cli ping
```

### Ollama Not Responding

```bash
# Check Ollama container
docker ps | grep ollama

# Test Ollama API
curl http://localhost:11434/api/tags
```

## Development Workflow

1. **Start the server**: `bin/dev`
2. **Open another terminal for console**: `bin/rails console`
3. **Run tests in another terminal**: `bundle exec rspec --format documentation`
4. **Start Sidekiq for background jobs**: `bundle exec sidekiq`

## Project Structure

```
dm_cortex/
├── app/
│   ├── models/          # 13 domain models ready
│   ├── controllers/     # Add your controllers here
│   ├── services/        # Add AI services here
│   ├── jobs/            # Sidekiq jobs
│   └── policies/        # Pundit authorization
├── db/
│   ├── migrate/         # All migrations complete
│   └── seeds.rb         # Add more seed data
├── spec/                # RSpec tests
└── bin/
    ├── dev              # Start with Tailwind
    └── dev-debug        # Start with debugging
```

## What's Working

✅ Full Rails 8 application
✅ 13 domain models with associations
✅ UUID primary keys throughout
✅ PostgreSQL with pgvector for embeddings
✅ Devise authentication (admin, client, user)
✅ Multi-tenancy foundation
✅ Money-rails for currency
✅ Test data created
✅ All migrations run successfully

## What's Next

The **foundation is complete**. You can now build:

1. AI Service Layer (OpenAI + Ollama integration)
2. API Controllers (REST endpoints)
3. Admin/Client UIs (Tailwind + Hotwire)
4. Background Jobs (Sidekiq workers)
5. Recommendation Engine
6. More seed data

## Need Help?

- **Console**: `bin/rails console`
- **Logs**: `tail -f log/development.log`
- **Database**: `bin/rails dbconsole`
- **Routes**: `bin/rails routes`

---

**Your DM Cortex platform is ready for development!**
