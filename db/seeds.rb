# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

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
  summary: "Support and resources for people affected by domestic violence and sexual assault.",
  description: <<~MARKDOWN
    Safe House Center supports people affected by domestic violence and sexual assault.

    Services may include safety planning, advocacy, emergency shelter, counseling, and
    connections to community resources.
  MARKDOWN
)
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

# ==============================================================================
# ==============================================================================

puts "~~~~~~ Creating Phases and Sub-Phases ~~~~~~"

phase_data = [
  {
    name: "Foundation",
    summary: "Building the foundational knowledge and skills",
    sub_phases: [
      { name: "Introduction", summary: "Getting started with basics" },
      { name: "Core Concepts", summary: "Understanding key principles" }
    ]
  },
  {
    name: "Situation Understanding",
    summary: "Evaluating current status and needs",
    sub_phases: [
      { name: "Initial Assessment", summary: "Baseline evaluation" },
      { name: " Needs Analysis", summary: "Identifying specific requirements" }
    ]
  },
  {
    name: "Learning",
    summary: "Building knowledge and skills",
    sub_phases: [
      { name: "Training", summary: "Formal training activities" },
      { name: "Skill Acquisition", summary: "Hands-on skill building" },
      { name: "Knowledge Sharing", summary: "Collaborative learning" }
    ]
  },
  {
    name: "Planning",
    summary: "Strategic planning and goal setting",
    sub_phases: [
      { name: "Goal Definition", summary: "Setting clear objectives" },
      { name: "Strategy Development", summary: "Creating action plans" },
      { name: "Resource Allocation", summary: "Assigning resources and timeline" }
    ]
  },
  {
    name: "Implementation",
    summary: "Putting plans into action",
    sub_phases: [
      { name: "Execution", summary: "Executing the plan" },
      { name: "Monitoring", summary: "Tracking progress" }
    ]
  },
  {
    name: "Support",
    summary: "Providing guidance and assistance",
    sub_phases: [
      { name: "Ongoing Support", summary: "Regular assistance and guidance" },
      { name: "Finding Mentors", summary: "One-on-one mentoring" }
    ]
  },
  {
    name: "Evaluation",
    summary: "Assessing outcomes and results",
    sub_phases: [
      { name: "Progress Review", summary: "Reviewing milestones achieved" },
      { name: "Impact Assessment", summary: "Measuring overall impact" },
      { name: "Feedback Collection", summary: "Gathering feedback for improvement" }
    ]
  },
  {
    name: "Action Phases",
    summary: "Integrating learning and achievements",
    sub_phases: [
      { name: "Documentation", summary: "Recording lessons learned" },
      { name: "Integration", summary: "Integrating into daily practice" }
    ]
  },
  {
    name: "Sustainability",
    summary: "Ensuring long-term success",
    sub_phases: [
      { name: "Maintenance", summary: "Maintaining progress and skills" },
      { name: "Continuous Improvement", summary: "Ongoing enhancement" }
    ]
  },
  {
    name: "Reflection & Perseverance",
    summary: "Reflecting on the journey and closing the cycle",
    sub_phases: [
      { name: "Reflection", summary: "Reflecting on experiences and growth" },
      { name: "Continuation", summary: "Living the process" }
    ]
  }
]

phases = {}
phase_data.each do |phase_info|
  phase = Phase.find_or_create_by!(name: phase_info[:name]) do |p|
    p.summary = phase_info[:summary]
  end
  phases[phase.name] = phase

  # Create sub-phases
  phase_info[:sub_phases].each do |sub_info|
    sub_phase = Phase.find_or_create_by!(name: sub_info[:name], parent_id: phase.id) do |p|
      p.summary = sub_info[:summary]
    end
  end

  puts "  ✓ Created phase: #{phase.name} with #{phase_info[:sub_phases].length} sub-phases"
end

# ==============================================================================
# RESOURCES
# ==============================================================================

puts "~~~~~~ Creating Resources ~~~~~~"

resource_names = [
  "Getting Started Guide",
  "Best Practices Handbook",
  "Case Study: Success Story",
  "Quick Reference Card",
  "Video Tutorial Series",
  "Interactive Worksheet",
  "Assessment Tool",
  "Implementation Checklist",
  "FAQ Document",
  "Resource Library Index"
]

resource_summaries = [
  "A comprehensive guide for getting started with the platform",
  "Best practices and guidelines for optimal usage",
  "Real-world example of successful implementation",
  "Quick reference for common tasks and procedures",
  "Step-by-step video tutorials for different skill levels",
  "Interactive exercises to reinforce learning",
  "Tools for assessing progress and understanding",
  "Checklist for implementing new features",
  "Frequently asked questions and answers",
  "Index of all available resources"
]

audience_types = AudienceType.order(:id).to_a

resource_count = 0
users.each do |email, user|
  user.authors.each do |author|
    # Each author creates 5-10 resources
    num_resources = rand(5..10)

    num_resources.times do |i|
      resource_name = "#{resource_names[i % resource_names.length]}"
      resource_summary = "#{resource_summaries[i % resource_summaries.length]}"
      sample_markdown = <<~MD
        **Overview**

        A comprehensive resource created by _#{author.pen_name}_ covering important information and guidance.

        - Key point one
        - Key point two

        ### How to use

        1. Read the overview
        2. Follow the checklist below

        ```text
        Checklist:
        - item A
        - item B
        ```

        [Learn more](https://example.org)
      MD

      resource = Resource.find_or_initialize_by(name: resource_name, summary: resource_summary, author_id: author.id)
      # Always use a markdown description for seeded resources so rendering can be verified.
      rich_text_description = resource.rich_text_description || resource.build_rich_text_description
      rich_text_description.body = sample_markdown
      resource.status = Resource.statuses[:published]
      # Seed in published state without running model validations that require approval.
      resource.save!(validate: false)
      puts "    ✓ Resource: #{resource.name} markdown: yes"

      # Assign to random phases and sub-phases
      phases_to_assign = Phase.all.sample(rand(2..4))
      phases_to_assign.each do |phase|
        PhaseResource.find_or_create_by!(phase_id: phase.id, resource_id: resource.id)
      end

      # Rotate through audience combinations so seed runs produce repeatable selections.
      audience_types_to_assign = audience_types.rotate(i % audience_types.length).first((i % 3) + 1)
      resource.audience_types = audience_types_to_assign

      resource_count += 1
    end

    puts "  ✓ Created #{num_resources} resources for author: #{author.pen_name}"
  end
end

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
