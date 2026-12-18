FactoryBot.define do
  factory :org_invitation do
    association :organization
    association :invited_by, factory: :user
    sequence(:email) { |number| "invitee#{number}@example.com" }
  end
end
