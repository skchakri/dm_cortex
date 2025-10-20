# Simplified seed file for DM Cortex
puts "🌱 Seeding DM Cortex with essential data..."

# Admin user
admin = User.find_or_create_by!(email: "admin@dmcortex.com") do |u|
  u.password = "password123"
  u.password_confirmation = "password123"
  u.role = "admin"
  u.status = "active"
end
puts "✓ Admin: #{admin.email}"

# Create a test client
acme = Client.find_or_create_by!(slug: "acme") do |c|
  c.name = "Acme E-commerce"
  c.email = "contact@acme.com"
  c.status = "active"
  c.monthly_token_quota = 500_000
  c.image_quota = 100
end
puts "✓ Client: #{acme.name}"

# Create client admin
acme_admin = User.find_or_create_by!(email: "admin@acme.com") do |u|
  u.password = "password123"
  u.password_confirmation = "password123"
  u.client = acme
  u.role = "client_admin"
  u.status = "active"
end
acme_admin.generate_api_token
acme_admin.save!
puts "✓ Client Admin: #{acme_admin.email}"

puts "\n✅ Seed complete!"
puts "🔑 Login at http://localhost:5000"
puts "   Admin: admin@dmcortex.com / password123"
puts "   Client: admin@acme.com / password123"
