require 'rails_helper'

RSpec.describe Organization, type: :model do
  it 'requires a name and a unique slug' do
    create(:organization, name: 'Research Group', slug: 'research-group')
    duplicate = build(:organization, name: 'Another Group', slug: 'research-group')

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:slug]).to include('has already been taken')
    expect(build(:organization, name: nil)).not_to be_valid
    expect(build(:organization, slug: nil)).not_to be_valid
  end

  it 'connects users through memberships and owns phases and resources directly' do
    organization = create(:organization)
    user = create(:user)
    phase = create(:phase, organization: organization)
    resource_owner = create(:user, email: 'organization-resource-owner@example.com')
    resource = create(:resource, author: resource_owner.authors.first, organization: organization)

    organization.org_users.create!(user: user)

    expect(organization.users).to contain_exactly(user)
    expect(organization.phases).to contain_exactly(phase)
    expect(organization.resources).to contain_exactly(resource)
    expect(user.organizations).to contain_exactly(organization)
    expect(phase.organization).to eq(organization)
    expect(resource.organization).to eq(organization)
  end
end
