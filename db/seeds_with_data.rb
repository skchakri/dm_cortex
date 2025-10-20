# Enhanced Seeds with Sample Data
# Run with: rails db:seed:replant SEEDS=seeds_with_data

puts "🌱 Starting enhanced seed with sample data..."

# Clean up existing data
puts "🧹 Cleaning up existing data..."
AiRequest.delete_all
Order.delete_all
ClientProduct.delete_all
ClientMarket.delete_all
User.where.not(role: 'admin').delete_all
Client.delete_all

# Create or find countries
puts "🌍 Creating countries..."
us = Country.find_or_create_by!(iso_code: "US") do |c|
  c.name = "United States"
  c.currency_iso = "USD"
  c.default_locale = "en-US"
  c.region = "North America"
end
puts "✅ Country: #{us.name}"

# Create Admin User if doesn't exist
admin_email = "admin@example.com"
admin = User.find_or_create_by!(email: admin_email) do |u|
  u.password = "password123"
  u.password_confirmation = "password123"
  u.role = :admin
  u.status = :active
end
puts "✅ Admin user: #{admin.email} (password: password123)"

# Create sample clients
puts "\n📊 Creating sample clients..."

client1 = Client.create!(
  name: "TechGear Solutions",
  business_type: "E-commerce",
  email: "contact@techgear.example.com",
  slug: "techgear",
  status: "active",
  default_model: "gpt-4o-mini",
  monthly_token_quota: 1_000_000,
  image_quota: 500,
  time_zone: "UTC"
)
puts "✅ Client: #{client1.name}"

client2 = Client.create!(
  name: "Fashion Forward",
  business_type: "Retail",
  email: "info@fashionforward.example.com",
  slug: "fashion-forward",
  status: "active",
  default_model: "gpt-4o-mini",
  monthly_token_quota: 500_000,
  image_quota: 250,
  time_zone: "UTC"
)
puts "✅ Client: #{client2.name}"

# Create users for each client
puts "\n👥 Creating sample users..."

[client1, client2].each do |client|
  # Admin user for client
  admin_user = User.create!(
    email: "admin@#{client.slug}.example.com",
    password: "password123",
    password_confirmation: "password123",
    role: :client_admin,
    status: :active,
    client: client
  )
  puts "  ✅ #{client.name} - Admin: #{admin_user.email}"

  # Regular users
  3.times do |i|
    user = User.create!(
      email: "user#{i+1}@#{client.slug}.example.com",
      password: "password123",
      password_confirmation: "password123",
      role: :user,
      status: :active,
      monthly_limit: 50_000,
      client: client
    )
    puts "  ✅ #{client.name} - User: #{user.email}"
  end
end

# Create markets and products for TechGear
puts "\n🛍️ Creating products for TechGear Solutions..."

electronics_market = client1.client_markets.create!(
  name: "Electronics",
  market_id: "electronics-us",
  country_iso: "US"
)
accessories_market = client1.client_markets.create!(
  name: "Accessories",
  market_id: "accessories-us",
  country_iso: "US"
)

tech_products = [
  {
    market: electronics_market,
    sku: "TECH-001",
    name: "Wireless Gaming Mouse",
    description: "High-precision wireless gaming mouse with RGB lighting, 16000 DPI sensor, and programmable buttons. Perfect for gamers and professionals.",
    price: 79.99
  },
  {
    market: electronics_market,
    sku: "TECH-002",
    name: "Mechanical Keyboard RGB",
    description: "Premium mechanical keyboard with Cherry MX switches, customizable RGB backlighting, and aluminum frame. Ideal for typing and gaming.",
    price: 149.99
  },
  {
    market: electronics_market,
    sku: "TECH-003",
    name: "USB-C Docking Station",
    description: "Multi-port USB-C docking station with dual 4K display support, ethernet, and fast charging. Essential for laptop users.",
    price: 199.99
  },
  {
    market: accessories_market,
    sku: "TECH-004",
    name: "Laptop Sleeve 15 inch",
    description: "Padded laptop sleeve with water-resistant exterior and multiple pockets. Protects your device in style.",
    price: 29.99
  },
  {
    market: accessories_market,
    sku: "TECH-005",
    name: "Wireless Earbuds Pro",
    description: "Premium wireless earbuds with active noise cancellation, 30-hour battery life, and crystal-clear sound quality.",
    price: 159.99
  },
  {
    market: electronics_market,
    sku: "TECH-006",
    name: "4K Webcam",
    description: "Professional 4K webcam with auto-focus, HDR, and built-in microphone. Perfect for video conferencing and streaming.",
    price: 129.99
  },
  {
    market: accessories_market,
    sku: "TECH-007",
    name: "Monitor Stand Adjustable",
    description: "Ergonomic monitor stand with height adjustment, cable management, and storage drawer. Improves workspace organization.",
    price: 49.99
  },
  {
    market: electronics_market,
    sku: "TECH-008",
    name: "Portable SSD 1TB",
    description: "Ultra-fast portable SSD with 1TB storage, USB-C connectivity, and shock-resistant design. Ideal for content creators.",
    price: 139.99
  }
]

tech_products.each do |product_data|
  product = client1.client_products.create!(
    client_market: product_data[:market],
    sku: product_data[:sku],
    name: product_data[:name],
    description: product_data[:description],
    price_cents: (product_data[:price] * 100).to_i,
    price_currency: "USD"
  )
  puts "  ✅ Product: #{product.name} (#{product.sku})"
end

# Create products for Fashion Forward
puts "\n👗 Creating products for Fashion Forward..."

clothing_market = client2.client_markets.create!(
  name: "Clothing",
  market_id: "clothing-us",
  country_iso: "US"
)
shoes_market = client2.client_markets.create!(
  name: "Footwear",
  market_id: "footwear-us",
  country_iso: "US"
)

fashion_products = [
  {
    market: clothing_market,
    sku: "FASH-001",
    name: "Classic Denim Jacket",
    description: "Timeless denim jacket in medium wash with button closure and chest pockets. A wardrobe essential for any season.",
    price: 89.99
  },
  {
    market: clothing_market,
    sku: "FASH-002",
    name: "Cotton T-Shirt White",
    description: "Premium cotton t-shirt in classic white. Soft, breathable, and perfect for everyday wear or layering.",
    price: 24.99
  },
  {
    market: shoes_market,
    sku: "FASH-003",
    name: "Running Sneakers Pro",
    description: "Professional running sneakers with advanced cushioning, breathable mesh upper, and responsive sole technology.",
    price: 119.99
  },
  {
    market: clothing_market,
    sku: "FASH-004",
    name: "Wool Blend Sweater",
    description: "Cozy wool blend sweater with crew neck and ribbed trim. Soft, warm, and stylish for cooler weather.",
    price: 79.99
  },
  {
    market: shoes_market,
    sku: "FASH-005",
    name: "Leather Boots Classic",
    description: "Handcrafted leather boots with durable sole and comfortable fit. Timeless style meets modern comfort.",
    price: 189.99
  }
]

fashion_products.each do |product_data|
  product = client2.client_products.create!(
    client_market: product_data[:market],
    sku: product_data[:sku],
    name: product_data[:name],
    description: product_data[:description],
    price_cents: (product_data[:price] * 100).to_i,
    price_currency: "USD"
  )
  puts "  ✅ Product: #{product.name} (#{product.sku})"
end

# Create sample orders
puts "\n📦 Creating sample orders..."

client1_users = client1.users.where(role: :user)
client1_products = client1.client_products.to_a

client1_users.each do |user|
  3.times do |i|
    products_for_order = [
      { sku: client1_products.sample.sku, quantity: rand(1..3), price: rand(20..150) },
      { sku: client1_products.sample.sku, quantity: rand(1..2), price: rand(20..150) }
    ]
    total = products_for_order.sum { |item| item[:price] * item[:quantity] }

    order = Order.create!(
      client: client1,
      user: user,
      external_order_id: "ORD-#{client1.id}-#{user.id}-#{i+1}",
      ordered_at: Time.current - rand(1..30).days,
      total_cents: (total * 100).to_i,
      currency: "USD",
      raw_payload: {
        items: products_for_order,
        status: ['pending', 'completed', 'completed', 'completed'].sample
      }
    )
    puts "  ✅ Order: #{order.external_order_id} for #{user.email}"
  end
end

puts "\n✨ Seed completed successfully!"
puts "\n📝 Summary:"
puts "  - Clients: #{Client.count}"
puts "  - Users: #{User.count} (including #{User.admins.count} system admin)"
puts "  - Products: #{ClientProduct.count}"
puts "  - Orders: #{Order.count}"
puts "\n🔑 Login credentials:"
puts "  System Admin: admin@example.com / password123"
puts "  TechGear Admin: admin@techgear.example.com / password123"
puts "  Fashion Forward Admin: admin@fashion-forward.example.com / password123"
puts "\n💡 You can now generate embeddings for products via the client portal!"
