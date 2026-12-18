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
      tagged_resource = create(:resource, name: 'Safety Guide', status: :published, author: owner.authors.first, organization: organization)
      untagged_resource = create(:resource, name: 'General Guide', status: :published, author: owner.authors.first)
      draft_resource = create(:resource, name: 'Internal Draft', status: :draft, author: owner.authors.first, organization: organization)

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
        expect(response.body).to include(phase_detail_organization_path(organization.slug, phase_id: owned_phase.id))
      end
    end

    it 'filters the phase tree by an organization phase and audience' do
      organization = create(:organization, slug: 'filtered-phase-owner')
      matching_phase = create(:phase, name: 'Matching Org Phase', organization: organization)
      matching_sub_phase = create(:phase, name: 'Matching Org Sub-Phase', parent: matching_phase, organization: organization)
      hidden_phase = create(:phase, name: 'Hidden Org Phase', organization: organization)
      other_organization = create(:organization, slug: 'unrelated-phase-owner')
      create(:phase, name: 'Other Org Phase', organization: other_organization)
      audience = create(:audience_type, name: 'Organization Audience')
      other_audience = create(:audience_type, name: 'Different Audience')
      owner = create(:user, email: 'organization-phase-index@example.com')
      matching_resource = create(:resource, name: 'Matching Org Resource', status: :published, author: owner.authors.first, organization: organization)
      hidden_resource = create(:resource, name: 'Hidden Org Resource', status: :published, author: owner.authors.first, organization: organization)
      create(:phase_resource, phase: matching_sub_phase, resource: matching_resource)
      create(:phase_resource, phase: hidden_phase, resource: hidden_resource)
      create(:resource_audience_type, resource: matching_resource, audience_type: audience)
      create(:resource_audience_type, resource: hidden_resource, audience_type: other_audience)

      get phases_organization_path(organization.slug), params: {
        phase_id: matching_phase.id,
        audience_type_id: audience.id
      }

      expect(response).to have_http_status(:ok)
      phase_sections = Nokogiri::HTML(response.body).at_css('#phase_sections_list')
      expect(phase_sections.text).to include(matching_phase.name, matching_sub_phase.name, matching_resource.name)
      expect(phase_sections.text).not_to include(hidden_phase.name, hidden_resource.name, 'Other Org Phase')
      expect(phase_sections['data-controller']).to include('phase-sticky')
    end
  end

  describe 'GET /:slug/phases/:phase_id' do
    it 'keeps parent and sub-phase navigation within the organization' do
      organization = create(:organization, slug: 'phase-detail-owner')
      parent = create(:phase, name: 'Organization Parent', organization: organization)
      child = create(:phase, name: 'Organization Child', parent: parent, organization: organization)
      other_organization = create(:organization, slug: 'phase-detail-other')
      other_phase = create(:phase, name: 'Other Organization Phase', organization: other_organization)
      author = create(:user, email: 'organization-phase-detail@example.com').authors.first
      published_resource = create(:resource, name: 'Published Organization Resource', status: :published, author: author, organization: organization)
      draft_resource = create(:resource, name: 'Draft Organization Resource', author: author, organization: organization)
      create(:phase_resource, phase: child, resource: published_resource)
      create(:phase_resource, phase: child, resource: draft_resource)
      parent_path = phase_detail_organization_path(organization.slug, phase_id: parent.id)
      child_path = phase_detail_organization_path(organization.slug, phase_id: child.id)

      get parent_path

      expect(response).to have_http_status(:ok)
      expect(Nokogiri::HTML(response.body).at_css("a[href='#{child_path}']")&.text).to eq(child.name)
      expect(Nokogiri::HTML(response.body).at_css('form')['action']).to eq(parent_path)

      get child_path

      expect(response).to have_http_status(:ok)
      expect(Nokogiri::HTML(response.body).at_css("a[href='#{parent_path}']")&.text).to eq(parent.name)
      expect(response.body).to include(published_resource.name)
      expect(response.body).not_to include(draft_resource.name)

      get phase_detail_organization_path(organization.slug, phase_id: other_phase.id)

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to include('could not find')
    end
  end

  describe 'GET /:slug/resources' do
    it 'uses the public resource filters while staying scoped to the organization' do
      organization = create(:organization, slug: 'resource-owner')
      phase = create(:phase, name: 'Organization Planning', organization: organization)
      sub_phase = create(:phase, name: 'Organization Preparation', parent: phase, organization: organization)
      other_organization = create(:organization, slug: 'other-resource-owner')
      other_phase = create(:phase, name: 'Other Organization Phase', organization: other_organization)
      audience = create(:audience_type, name: 'Resource Audience')
      owner = create(:user, email: 'organization-resource-index@example.com')
      matching_resource = create(:resource, name: 'Organization Match', status: :published, author: owner.authors.first, organization: organization)
      other_phase_resource = create(:resource, name: 'Other Phase Resource', status: :published, author: owner.authors.first, organization: other_organization)
      unassociated_resource = create(:resource, name: 'Unassociated Resource', status: :published, author: owner.authors.first, organization: organization)
      [ matching_resource, other_phase_resource, unassociated_resource ].each do |resource|
        create(:resource_audience_type, resource: resource, audience_type: audience)
      end
      create(:phase_resource, phase: sub_phase, resource: matching_resource)
      create(:phase_resource, phase: other_phase, resource: other_phase_resource)

      get resources_organization_path(organization.slug), params: {
        phase_id: phase.id,
        audience_type_id: audience.id
      }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(matching_resource.name, 'Filter resources', 'Organization Planning')
      expect(response.body).not_to include(other_phase_resource.name, unassociated_resource.name, 'Other Organization Phase')
      phase_options = Nokogiri::HTML(response.body).css('#phase_id option').map(&:text)
      expect(phase_options).to include('All phases', phase.name)
      expect(phase_options).not_to include(other_phase.name, sub_phase.name)
    end
  end
end
