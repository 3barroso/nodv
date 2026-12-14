require 'rails_helper'

RSpec.describe 'Resources', type: :request do
  describe 'GET /resources' do
    it 'filters by parent phase and audience, and sorts by creation date' do
      parent_phase = create(:phase, name: 'Research')
      sub_phase = create(:phase, name: 'Fieldwork', parent: parent_phase)
      other_phase = create(:phase, name: 'Publishing')
      matching_audience = create(:audience_type, name: 'Researchers')
      other_audience = create(:audience_type, name: 'Public')
      author = create(:user, email: 'resources-index@example.com').authors.first

      parent_resource = create(:resource, name: 'Parent resource', status: :published, author: author)
      child_resource = create(:resource, name: 'Child resource', status: :published, author: author)
      other_audience_resource = create(:resource, name: 'Other audience resource', status: :published, author: author)
      other_phase_resource = create(:resource, name: 'Other phase resource', status: :published, author: author)
      draft_resource = create(:resource, name: 'Draft resource', status: :draft, author: author)
      archived_resource = create(:resource, name: 'Archived resource', status: :archived, author: author)

      create(:phase_resource, phase: parent_phase, resource: parent_resource)
      create(:phase_resource, phase: sub_phase, resource: child_resource)
      create(:phase_resource, phase: sub_phase, resource: other_audience_resource)
      create(:phase_resource, phase: other_phase, resource: other_phase_resource)
      create(:phase_resource, phase: parent_phase, resource: draft_resource)
      create(:phase_resource, phase: parent_phase, resource: archived_resource)
      [ parent_resource, child_resource ].each do |resource|
        create(:resource_audience_type, resource: resource, audience_type: matching_audience)
      end
      create(:resource_audience_type, resource: other_audience_resource, audience_type: other_audience)
      create(:resource_audience_type, resource: other_phase_resource, audience_type: matching_audience)

      parent_resource.update_column(:created_at, 2.days.ago)
      child_resource.update_column(:created_at, 1.day.ago)

      get resources_path, params: {
        phase_id: parent_phase.id,
        audience_type_id: matching_audience.id,
        sort: 'created_at_asc'
      }

      expect(response).to have_http_status(:ok)
      expect(response.body.index(parent_resource.name)).to be < response.body.index(child_resource.name)
      expect(response.body).to include("#{parent_phase.name} / #{sub_phase.name}")
      expect(response.body).to include(resource_path(parent_resource), resource_path(child_resource))
      expect(response.body).not_to include(other_audience_resource.name, other_phase_resource.name, draft_resource.name, archived_resource.name)
    end

    it 'defaults to newest first and offers top-level phases in the filter' do
      parent_phase = create(:phase, name: 'Planning')
      sub_phase = create(:phase, name: 'Scoping', parent: parent_phase)
      author = create(:user, email: 'resources-sort@example.com').authors.first
      older_resource = create(:resource, name: 'Older resource', status: :published, author: author)
      newer_resource = create(:resource, name: 'Newer resource', status: :published, author: author)
      older_resource.update_column(:created_at, 2.days.ago)
      newer_resource.update_column(:created_at, 1.day.ago)

      get resources_path

      expect(response).to have_http_status(:ok)
      expect(response.body.index(newer_resource.name)).to be < response.body.index(older_resource.name)
      phase_options = Nokogiri::HTML(response.body).css("#phase_id option")
      expect(phase_options.map(&:text)).to include("All phases", parent_phase.name)
      expect(phase_options.map { |option| option["value"] }).not_to include(sub_phase.id.to_s)
    end
  end

  describe 'GET /resources/:id' do
    it 'shows a published resource to an unauthenticated visitor' do
      owner = create(:user, email: 'published-resource-owner@example.com')
      resource = create(:resource, name: 'Public resource', status: :published, author: owner.authors.first)
      resource.pdf.attach(io: StringIO.new("%PDF-1.4\n"), filename: 'whole-document.pdf', content_type: 'application/pdf')

      get resource_path(resource)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(resource.name)
      pdf_viewer = Nokogiri::HTML(response.body).at_css('iframe[title="whole-document.pdf"]')
      expect(pdf_viewer['src']).to eq(pdf_resource_path(resource))
      expect(response.body).to include('Open PDF in a new tab')

      get pdf_resource_path(resource)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('application/pdf')
      expect(response.body).to include('%PDF-1.4')
    end

    it 'does not serve a draft resource PDF to an unauthenticated visitor' do
      owner = create(:user, email: 'private-resource-pdf-owner@example.com')
      resource = create(:resource, name: 'Private PDF', status: :draft, author: owner.authors.first)
      resource.pdf.attach(io: StringIO.new("%PDF-1.4\n"), filename: 'private.pdf', content_type: 'application/pdf')

      get pdf_resource_path(resource)

      expect(response).to redirect_to(resources_path)
      expect(response.body).not_to include('%PDF-1.4')
    end

    it 'redirects an unauthenticated visitor for a draft resource' do
      owner = create(:user, email: 'draft-resource-owner@example.com')
      resource = create(:resource, name: 'Private draft', status: :draft, author: owner.authors.first)

      get resource_path(resource)

      expect(response).to redirect_to(resources_path)
      expect(flash[:alert]).to eq('Resource not found.')
    end

    it 'allows the owning user to view a draft resource' do
      owner = create(:user, email: 'draft-resource-viewer@example.com', password: 'password123')
      resource = create(:resource, name: 'Owner draft', status: :draft, author: owner.authors.first)
      post session_path, params: { email: owner.email, password: 'password123' }

      get resource_path(resource)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(resource.name)
    end

    it 'allows an admin to view an archived resource' do
      owner = create(:user, email: 'archived-resource-owner@example.com')
      admin = create(:user, admin: true, email: 'archived-resource-admin@example.com', password: 'password123')
      resource = create(:resource, name: 'Archived resource', status: :archived, author: owner.authors.first)
      post session_path, params: { email: admin.email, password: 'password123' }

      get resource_path(resource)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(resource.name)
    end
  end
end
