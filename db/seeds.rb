# frozen_string_literal: true

puts "🌱 Seeding DM Cortex platform..."

# Clean existing data in development
if Rails.env.development?
  puts "🧹 Cleaning existing data..."
  [TokenUsage, AiResponse, AiRequest, OrderItem, Order, PurchaseProfile, UserContext,
   ClientProduct, ClientMarket, User, Client].each do |model|
    model.destroy_all
  end
end

# ============================================================================
# ADMIN USER
# ============================================================================
puts "\n👤 Creating admin user..."
admin = User.create!(
  email: "admin@dmcortex.com",
  password: "password123",
  password_confirmation: "password123",
  role: "admin",
  status: "active"
)
puts "   ✓ Admin created: #{admin.email}"

# ============================================================================
# CLIENTS (TENANTS)
# ============================================================================
puts "\n🏢 Creating client organizations..."

# Client 1: E-commerce startup (generous quota)
acme = Client.create!(
  name: "Acme E-commerce",
  business_type: "E-commerce",
  email: "contact@acme-ecommerce.com",
  slug: "acme",
  status: "active",
  time_zone: "Eastern Time (US & Canada)",
  default_model: "gpt-4o-mini",
  monthly_token_quota: 500_000,
  image_quota: 100
)
puts "   ✓ #{acme.name} (slug: #{acme.slug})"

# Client 2: SaaS company (medium quota)
techcorp = Client.create!(
  name: "TechCorp Solutions",
  business_type: "SaaS",
  email: "info@techcorp.io",
  slug: "techcorp",
  status: "active",
  time_zone: "Pacific Time (US & Canada)",
  default_model: "gpt-4o-mini",
  monthly_token_quota: 250_000,
  image_quota: 50
)
puts "   ✓ #{techcorp.name} (slug: #{techcorp.slug})"

# Client 3: Small business (limited quota)
boutique = Client.create!(
  name: "Boutique Fashion Co",
  business_type: "Retail",
  email: "hello@boutiquefashion.com",
  slug: "boutique",
  status: "active",
  time_zone: "Central Time (US & Canada)",
  default_model: "gpt-4o-mini",
  monthly_token_quota: 100_000,
  image_quota: 25
)
puts "   ✓ #{boutique.name} (slug: #{boutique.slug})"

# ============================================================================
# MARKETS
# ============================================================================
puts "\n🌍 Creating markets..."

markets_data = [
  { market_id: "en-US", name: "United States", country_iso: "US" },
  { market_id: "en-GB", name: "United Kingdom", country_iso: "GB" },
  { market_id: "es-MX", name: "Mexico", country_iso: "MX" },
  { market_id: "fr-FR", name: "France", country_iso: "FR" },
  { market_id: "de-DE", name: "Germany", country_iso: "DE" }
]

[acme, techcorp, boutique].each do |client|
  markets_data.each do |market_data|
    client.client_markets.create!(market_data)
  end
  puts "   ✓ Created #{markets_data.count} markets for #{client.name}"
end

# ============================================================================
# USERS
# ============================================================================
puts "\n👥 Creating users..."

# Acme users
acme_admin = User.create!(
  email: "admin@acme-ecommerce.com",
  password: "password123",
  password_confirmation: "password123",
  client: acme,
  role: "client_admin",
  status: "active",
  monthly_limit: nil  # Unlimited
)
acme_admin.generate_api_token
acme_admin.save!
puts "   ✓ Acme admin: #{acme_admin.email} (API token generated)"

acme_api_user = User.create!(
  email: "api@acme-ecommerce.com",
  password: "password123",
  password_confirmation: "password123",
  client: acme,
  role: "user",
  status: "active",
  monthly_limit: 50_000
)
acme_api_user.generate_api_token
acme_api_user.save!
puts "   ✓ Acme API user: #{acme_api_user.email} (API token generated)"

# TechCorp users
techcorp_admin = User.create!(
  email: "admin@techcorp.io",
  password: "password123",
  password_confirmation: "password123",
  client: techcorp,
  role: "client_admin",
  status: "active"
)
techcorp_admin.generate_api_token
techcorp_admin.save!
puts "   ✓ TechCorp admin: #{techcorp_admin.email} (API token generated)"

# Boutique users
boutique_admin = User.create!(
  email: "owner@boutiquefashion.com",
  password: "password123",
  password_confirmation: "password123",
  client: boutique,
  role: "client_admin",
  status: "active"
)
boutique_admin.generate_api_token
boutique_admin.save!
puts "   ✓ Boutique admin: #{boutique_admin.email} (API token generated)"

# ============================================================================
# PRODUCTS
# ============================================================================
puts "\n📦 Creating products..."

# Acme E-commerce products
acme_us_market = acme.client_markets.find_by(market_id: "en-US")

acme_products = [
  # Electronics
  { sku: "LAPTOP-001", name: "Premium Laptop Pro 15\"", description: "High-performance laptop with 16GB RAM, 512GB SSD, perfect for professionals and creators", price: 1299.99, category: "Electronics" },
  { sku: "PHONE-001", name: "Smartphone X Plus", description: "Latest smartphone with 5G, 128GB storage, triple camera system", price: 899.99, category: "Electronics" },
  { sku: "TABLET-001", name: "Tablet Ultra 11\"", description: "Premium tablet with stylus support, perfect for note-taking and drawing", price: 699.99, category: "Electronics" },
  { sku: "WATCH-001", name: "Smart Watch Pro", description: "Fitness tracker with heart rate monitor, GPS, and 7-day battery life", price: 299.99, category: "Electronics" },
  { sku: "HEADPHONE-001", name: "Wireless Noise-Canceling Headphones", description: "Premium audio quality with active noise cancellation and 30-hour battery", price: 349.99, category: "Electronics" },

  # Home & Kitchen
  { sku: "COFFEE-001", name: "Premium Coffee Maker", description: "Programmable coffee maker with thermal carafe, makes 12 cups", price: 89.99, category: "Home & Kitchen" },
  { sku: "BLENDER-001", name: "High-Speed Blender", description: "1500W professional blender for smoothies, soups, and nut butters", price: 129.99, category: "Home & Kitchen" },
  { sku: "VACUUM-001", name: "Robot Vacuum Cleaner", description: "Smart robot vacuum with mapping, app control, and auto-recharge", price: 399.99, category: "Home & Kitchen" },
  { sku: "AIRFRYER-001", name: "Digital Air Fryer", description: "6-quart air fryer with 8 presets, healthy cooking with little to no oil", price: 119.99, category: "Home & Kitchen" },
  { sku: "MIXER-001", name: "Stand Mixer 5-Quart", description: "Powerful stand mixer with 10 speeds and multiple attachments", price: 249.99, category: "Home & Kitchen" },

  # Sports & Outdoors
  { sku: "YOGA-001", name: "Premium Yoga Mat", description: "Extra thick non-slip yoga mat with carrying strap, eco-friendly material", price: 39.99, category: "Sports & Outdoors" },
  { sku: "DUMBBELL-001", name: "Adjustable Dumbbell Set", description: "Space-saving adjustable dumbbells, 5-52.5 lbs per dumbbell", price: 299.99, category: "Sports & Outdoors" },
  { sku: "TENT-001", name: "4-Person Camping Tent", description: "Waterproof tent with easy setup, perfect for family camping trips", price: 179.99, category: "Sports & Outdoors" },
  { sku: "BACKPACK-001", name: "Hiking Backpack 40L", description: "Durable hiking backpack with hydration system compatibility", price: 89.99, category: "Sports & Outdoors" },
  { sku: "BIKE-001", name: "Mountain Bike 27.5\"", description: "Full suspension mountain bike with 21 speeds, aluminum frame", price: 599.99, category: "Sports & Outdoors" },

  # Books & Media
  { sku: "EREADER-001", name: "E-Reader 7\"", description: "High-resolution e-reader with adjustable warm light, holds thousands of books", price: 139.99, category: "Books & Media" },
  { sku: "SPEAKER-001", name: "Portable Bluetooth Speaker", description: "Waterproof speaker with 360-degree sound and 20-hour battery", price: 79.99, category: "Books & Media" },

  # Office Supplies
  { sku: "DESK-001", name: "Adjustable Standing Desk", description: "Electric height-adjustable desk, 48x30 inches, memory presets", price: 499.99, category: "Office" },
  { sku: "CHAIR-001", name: "Ergonomic Office Chair", description: "Mesh back office chair with lumbar support and adjustable arms", price: 299.99, category: "Office" },
  { sku: "MONITOR-001", name: "27\" 4K Monitor", description: "Ultra HD monitor with IPS panel, perfect for productivity and design", price: 449.99, category: "Office" },
  { sku: "KEYBOARD-001", name: "Mechanical Keyboard RGB", description: "Gaming keyboard with RGB backlighting and programmable keys", price: 129.99, category: "Office" }
]

acme_products.each do |product_data|
  category = product_data.delete(:category)
  price = product_data.delete(:price)

  product = acme.client_products.create!(
    **product_data,
    client_market: acme_us_market,
    price_cents: (price * 100).to_i,
    price_currency: "USD",
    metadata: { category: category, featured: [true, false].sample }
  )
  puts "   ✓ #{product.sku}: #{product.name}"
end

puts "   📊 Total Acme products: #{acme.client_products.count}"

# TechCorp products (SaaS - different type)
techcorp_us_market = techcorp.client_markets.find_by(market_id: "en-US")

techcorp_products = [
  { sku: "SAAS-BASIC", name: "Basic Plan", description: "Entry-level plan for small teams, up to 5 users", price: 29.99, category: "SaaS" },
  { sku: "SAAS-PRO", name: "Professional Plan", description: "Advanced features for growing teams, up to 25 users", price: 99.99, category: "SaaS" },
  { sku: "SAAS-ENT", name: "Enterprise Plan", description: "Full-featured plan for large organizations, unlimited users", price: 499.99, category: "SaaS" },
  { sku: "ADDON-STORAGE", name: "Extra Storage", description: "Additional 1TB of cloud storage", price: 19.99, category: "Add-ons" },
  { sku: "ADDON-API", name: "API Access", description: "Premium API access with higher rate limits", price: 49.99, category: "Add-ons" }
]

techcorp_products.each do |product_data|
  category = product_data.delete(:category)
  price = product_data.delete(:price)

  product = techcorp.client_products.create!(
    **product_data,
    client_market: techcorp_us_market,
    price_cents: (price * 100).to_i,
    price_currency: "USD",
    metadata: { category: category, subscription: true }
  )
  puts "   ✓ #{product.sku}: #{product.name}"
end

puts "   📊 Total TechCorp products: #{techcorp.client_products.count}"

# Boutique products
boutique_us_market = boutique.client_markets.find_by(market_id: "en-US")

boutique_products = [
  { sku: "DRESS-001", name: "Summer Floral Dress", description: "Elegant floral print dress, perfect for summer events", price: 89.99, category: "Dresses" },
  { sku: "JEANS-001", name: "Premium Denim Jeans", description: "High-quality denim jeans with perfect fit", price: 79.99, category: "Bottoms" },
  { sku: "BLOUSE-001", name: "Silk Blouse", description: "Luxurious silk blouse for professional and casual wear", price: 69.99, category: "Tops" },
  { sku: "JACKET-001", name: "Leather Jacket", description: "Classic leather jacket, timeless style", price: 199.99, category: "Outerwear" },
  { sku: "HANDBAG-001", name: "Designer Handbag", description: "Premium leather handbag with multiple compartments", price: 149.99, category: "Accessories" }
]

boutique_products.each do |product_data|
  category = product_data.delete(:category)
  price = product_data.delete(:price)

  product = boutique.client_products.create!(
    **product_data,
    client_market: boutique_us_market,
    price_cents: (price * 100).to_i,
    price_currency: "USD",
    metadata: { category: category, season: "Spring/Summer" }
  )
  puts "   ✓ #{product.sku}: #{product.name}"
end

puts "   📊 Total Boutique products: #{boutique.client_products.count}"

# ============================================================================
# SAMPLE ORDERS
# ============================================================================
puts "\n🛒 Creating sample orders..."

# Create some orders for Acme
5.times do |i|
  order = acme.orders.create!(
    user: acme_api_user,
    client_market: acme_us_market,
    external_order_id: "ACME-#{Time.current.to_i}-#{i}",
    status: "completed",
    currency: "USD",
    created_at: rand(1..30).days.ago
  )

  # Add 2-4 random items to each order
  rand(2..4).times do
    product = acme.client_products.order("RANDOM()").first
    order.order_items.create!(
      client_product: product,
      quantity: rand(1..3),
      unit_price_cents: product.price_cents,
      currency: "USD"
    )
  end

  # Calculate total
  total = order.order_items.sum { |item| item.quantity * item.unit_price_cents }
  order.update!(total_cents: total)
end

puts "   ✓ Created #{acme.orders.count} orders for Acme"

# ============================================================================
# SAMPLE AI REQUESTS
# ============================================================================
puts "\n🤖 Creating sample AI requests..."

# Create some AI requests for variety
ai_request_types = ["text_generation", "translation", "embedding"]

5.times do
  request = acme.ai_requests.create!(
    user: acme_api_user,
    request_type: ai_request_types.sample,
    provider: "ollama",
    model: "qwen2.5:14b",
    input_text: "Sample request text",
    input_tokens: rand(100..500),
    status: "completed",
    created_at: rand(1..7).days.ago
  )

  request.create_ai_response!(
    response_text: "Sample AI response",
    output_tokens: rand(200..800),
    total_time_ms: rand(1000..5000)
  )
end

puts "   ✓ Created #{acme.ai_requests.count} AI requests for Acme"

# ============================================================================
# SUMMARY
# ============================================================================
puts "\n" + "=" * 60
puts "✅ SEED DATA COMPLETE!"
puts "=" * 60
puts ""
puts "📊 Summary:"
puts "  • Clients: #{Client.count}"
puts "  • Markets: #{ClientMarket.count}"
puts "  • Users: #{User.count}"
puts "  • Products: #{ClientProduct.count}"
puts "  • Orders: #{Order.count}"
puts "  • AI Requests: #{AiRequest.count}"
puts ""
puts "🔑 Login Credentials:"
puts "  ┌─ Admin Portal (http://localhost:5000/admin/dashboard)"
puts "  │  Email: admin@dmcortex.com"
puts "  │  Password: password123"
puts "  │"
puts "  ├─ Acme Client Portal (http://localhost:5000/client_portal/dashboard)"
puts "  │  Email: admin@acme-ecommerce.com"
puts "  │  Password: password123"
puts "  │"
puts "  ├─ TechCorp Client Portal"
puts "  │  Email: admin@techcorp.io"
puts "  │  Password: password123"
puts "  │"
puts "  └─ Boutique Client Portal"
puts "     Email: owner@boutiquefashion.com"
puts "     Password: password123"
puts ""
puts "🔧 Next Steps:"
puts "  1. Generate embeddings: rails runner 'GenerateMissingEmbeddingsJob.perform_now'"
puts "  2. Visit http://localhost:5000 and login"
puts "  3. Explore the dashboards and features!"
puts ""
