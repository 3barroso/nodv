# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

require_relative "seeds/phases"
require_relative "seeds/resources"

# Create Audience Type objects
puts "~~~~~~ Creating Audience Type Objects ~~~~~~"
[ 'Family', 'Friend', 'Survivor', 'Expert' ].each do |type|
  AudienceType.find_or_create_by!(name: type)
end

# ==============================================================================
# USERS AND AUTHORS
# ==============================================================================

puts "~~~~~~ Creating Users and Authors ~~~~~~"

users_data = [
  { email: "admin@nodv.org", password: "hello", admin: true, authors: [ "Admin Author" ] },
  { email: "sarah@nodv.org", password: "password123", admin: false, authors: [ "Sarah Mitchell", "S. M. Writer" ] },
  { email: "james@nodv.org", password: "password123", admin: false, authors: [ "James Chen", "J.C. Resources" ] },
  { email: "maya@nodv.org", password: "password123", admin: false, authors: [ "Maya Patel" ] },
  { email: "david@nodv.org", password: "password123", admin: false, authors: [ "David Thompson", "D. T. Contributor" ] }
]

users = {}
users_data.each do |user_data|
  email = user_data[:email]
  user = User.find_or_create_by!(email: email) do |u|
    u.password = user_data[:password]
    u.password_confirmation = user_data[:password]
    u.admin = user_data[:admin]
  end

  users[email] = user
end

# ==============================================================================
# USER REQUESTS
# ==============================================================================

organization = Organization.find_or_initialize_by(slug: "safehouse")
organization.assign_attributes(
  name: "Safe House Center",
  summary: "Support and resources for people affected by domestic violence and sexual assault."
)
organization.save!
organization.description = <<~MARKDOWN
    Safe House Center supports people affected by domestic violence and sexual assault.

    Services may include safety planning, advocacy, emergency shelter, counseling, and
    connections to community resources.
MARKDOWN
organization.save!

[
  [ "sarah@nodv.org", true ],
  [ "james@nodv.org", false ],
  [ "maya@nodv.org", false ]
].each do |email, admin|
  org_user = organization.org_users.find_or_initialize_by(user: users.fetch(email))
  org_user.update!(admin: admin)
end

puts "~~~~~~ Creating Seeded Organization User Requests ~~~~~~"

existing_user_requests = users_data.map do |user_data|
  user = users[user_data[:email]]
  request_data = {
    email: user_data[:email],
    first_name: user_data[:authors].first.split.first,
    last_name: user_data[:authors].first.split.last || "User",
    organization: organization,
    purpose: "Contribute to the Safe House Center resource library.",
    reason: "Approved sample membership for seeded account.",
    reviewed: true,
    approved: true,
    submitted: true,
    review_confirmed_at: 1.week.ago,
    reviewed_by: users["admin@nodv.org"],
    created_user: user
  }

  request = organization.user_requests.find_or_initialize_by(email: request_data[:email])
  request.assign_attributes(
    first_name: request_data[:first_name],
    last_name: request_data[:last_name],
    purpose: request_data[:purpose],
    reason: request_data[:reason],
    submitted: request_data[:submitted],
    reviewed: request_data[:reviewed],
    approved: request_data[:approved],
    review_confirmed_at: request_data[:review_confirmed_at],
    reviewed_by: request_data[:reviewed_by],
    created_user: request_data[:created_user]
  )
  request.save!(validate: false)
  request
end

users_data.each do |user_data|
  user = users[user_data[:email]]

  user_data[:authors].each_with_index do |pen_name, index|
    user.authors.find_or_create_by!(pen_name: pen_name) do |author|
      author.primary = (index == 0)
      author.information = "Author bio for #{pen_name}"
    end
  end

  puts "  ✓ Created user: #{user_data[:email]} with #{user_data[:authors].length} author(s)"
end

puts "  ✓ Created organization: #{organization.name} with 3 users"

additional_requests = [
  {
    email: "niara@example.com",
    first_name: "Nia",
    last_name: "Lopez",
    purpose: "Access the resource library",
    reason: "I need to review materials for my case load.",
    submitted: true
  },
  {
    email: "omar@example.com",
    first_name: "Omar",
    last_name: "Singh",
    purpose: "Submit and manage resources",
    reason: "I will coordinate support plans for families.",
    submitted: true
  },
  {
    email: "talia@example.com",
    first_name: "Tia",
    last_name: "Brooks",
    purpose: "Review and contribute content",
    reason: "I need to help prepare educational resources.",
    submitted: true
  }
]

additional_requests.each do |request_data|
  # Avoid duplicate pending requests causing validation failures.
  request = organization.user_requests.find_or_initialize_by(email: request_data[:email])
  request.assign_attributes(request_data)
  # Use validate: false during seeding so existing app validations (unique pending request) don't break db setup.
  if request.persisted?
    puts "  • Skipping existing request for: #{request.email}"
  else
    request.save!(validate: false)
    puts "  ✓ Created pending request for: #{request.email}"
    puts "  ✓ Account creation is available after invitation acceptance"
  end
end

rejection_data = {
  reviewed: true,
  approved: false,
  rejection_reason: "No supporting documentation",
  reviewed_by: User.first,
  review_confirmed_at: Time.current
}

# Reject last 2
UserRequest.last(2).each do |request|
  request.update!(rejection_data)
end

last_request = UserRequest.last
retry_request = UserRequest.new(
  organization: organization,
  email: last_request.email,
  first_name: last_request.first_name,
  last_name: last_request.last_name,
  purpose: "Help families",
  reason: "I have a deep knowledge and experience of family support."
)
retry_request.save!

puts "~~~~~~ Creating Phases and Sub-Phases ~~~~~~"
phases = NodvSeeds.seed_phases!
OrganizationPhaseTemplate.call(organization)

# ==============================================================================
# RESOURCES
# ==============================================================================

puts "~~~~~~ Creating Resources ~~~~~~"
authors = users_data.flat_map do |user_data|
  users.fetch(user_data[:email]).authors.order(:id).to_a
end
audience_types_by_name = AudienceType.all.index_by(&:name)
publisher = users.fetch("admin@nodv.org")
NodvSeeds.seed_resources!(phases: phases, authors: authors, audience_types: audience_types_by_name, publisher: publisher)
NodvSeeds.seed_organization_resources!(
  organization: organization,
  author: authors.first,
  publisher: publisher,
  audience_types: audience_types_by_name
)

# ==============================================================================
# SUMMARY
# ==============================================================================

puts "\n~~~~~~ Seed Data Summary ~~~~~~"
puts "✓ Users: #{User.count}"
puts "✓ Authors: #{Author.count}"
puts "✓ User Requests: #{UserRequest.count}"
puts "✓ Phases: #{Phase.where(parent_id: nil).count} top-level, #{Phase.where.not(parent_id: nil).count} sub-phases"
puts "✓ Resources: #{Resource.count}"
puts "✓ Phase Resources: #{PhaseResource.count}"
puts "✓ Audience Types: #{AudienceType.count}"
puts "✓ Resource Audience Types: #{ResourceAudienceType.count}"
puts "\n✅ Seed data successfully loaded!"
