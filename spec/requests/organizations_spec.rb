require 'rails_helper'

RSpec.describe 'Organizations', type: :request do
  describe 'GET /organizations' do
    it 'filters organizations by name without regard to case' do
      matching = create(:organization, name: 'Safe House Center', slug: 'safehouse')
      create(:organization, name: 'Community Library', slug: 'community-library')

      get organizations_path, params: { name: 'safe house' }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(matching.name, organization_root_path(matching.slug))
      expect(response.body).not_to include('Community Library')
    end
  end

  describe 'GET /:slug' do
    it 'shows only phases and published resources associated with the organization' do
      organization = create(:organization, name: 'Safe House Center', slug: 'safehouse')
      tagged_phase = create(:phase, name: 'Safety Planning', summary: 'Plan for immediate and ongoing safety.')
      untagged_phase = create(:phase, name: 'Unrelated Phase')
      owner = create(:user, email: 'organization-resources@example.com')
      tagged_resource = create(:resource, name: 'Safety Guide', status: :published, author: owner.authors.first)
      untagged_resource = create(:resource, name: 'General Guide', status: :published, author: owner.authors.first)
      draft_resource = create(:resource, name: 'Internal Draft', status: :draft, author: owner.authors.first)

      organization.org_phases.create!(phase: tagged_phase)
      organization.org_resources.create!(resource: tagged_resource)
      organization.org_resources.create!(resource: draft_resource)

      get organization_root_path(organization.slug)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(organization.name, organization.summary.to_s, tagged_phase.name, tagged_resource.name)
      expect(response.body).not_to include(untagged_phase.name, untagged_resource.name, draft_resource.name)
    end
  end
end
