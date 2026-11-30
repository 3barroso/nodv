require 'rails_helper'

RSpec.describe ResourceAudienceType, type: :model do
  it 'belongs to a resource and audience type' do
    owner = create(:user, email: 'resource-audience-owner@example.com')
    resource = create(:resource, author: owner.authors.first)
    audience = create(:audience_type, name: 'Professionals')

    association = create(:resource_audience_type, resource: resource, audience_type: audience)

    expect(association.resource).to eq(resource)
    expect(association.audience_type).to eq(audience)
  end

  it 'requires a resource and audience type' do
    association = described_class.new

    expect(association).not_to be_valid
    expect(association.errors[:resource]).to be_present
    expect(association.errors[:audience_type]).to be_present
  end
end
