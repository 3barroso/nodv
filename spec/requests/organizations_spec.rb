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
      tagged_phase = create(:phase, name: 'Safety Planning', summary: 'Plan for immediate and ongoing safety.', organization: organization)
      untagged_phase = create(:phase, name: 'Unrelated Phase')
      owner = create(:user, email: 'organization-resources@example.com')
      tagged_resource = create(:resource, name: 'Safety Guide', status: :published, author: owner.authors.first)
      untagged_resource = create(:resource, name: 'General Guide', status: :published, author: owner.authors.first)
      draft_resource = create(:resource, name: 'Internal Draft', status: :draft, author: owner.authors.first)

      organization.org_resources.create!(resource: tagged_resource)
      organization.org_resources.create!(resource: draft_resource)

      get organization_root_path(organization.slug)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(organization.name, organization.summary.to_s, tagged_phase.name, tagged_resource.name)
      expect(response.body).not_to include(untagged_phase.name, untagged_resource.name, draft_resource.name)
    end
  end

  describe 'GET /:slug/phases' do
    it 'lists only phases owned by the organization when addressed by slug or ID' do
      organization = create(:organization, slug: 'phase-owner')
      other_organization = create(:organization, slug: 'other-owner')
      owned_phase = create(:phase, name: 'Owned Phase', organization: organization)
      create(:phase, name: 'Other Organization Phase', organization: other_organization)
      create(:phase, name: 'Public Phase')

      [ organization.slug, organization.id ].each do |identifier|
        get phases_organization_path(identifier)

        expect(response).to have_http_status(:ok)
        phase_list = Nokogiri::HTML(response.body).text
        expect(phase_list).to include(owned_phase.name)
        expect(phase_list).not_to include('Other Organization Phase', 'Public Phase')
      end
    end
  end
end
