require 'rails_helper'

RSpec.describe AudienceType, type: :model do
  it 'requires a unique name' do
    create(:audience_type, name: 'Researchers')

    duplicate = build(:audience_type, name: 'Researchers')

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:name]).to include('has already been taken')
  end

  it 'connects resources through resource audience types' do
    audience = create(:audience_type, name: 'Students')
    owner = create(:user, email: 'audience-resource-owner@example.com')
    resource = create(:resource, author: owner.authors.first)
    create(:resource_audience_type, resource: resource, audience_type: audience)

    expect(audience.resources).to contain_exactly(resource)
  end
end
