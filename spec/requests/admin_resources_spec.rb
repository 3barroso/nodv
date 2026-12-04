require 'rails_helper'

RSpec.describe 'Admin::Resources', type: :request do
  def sign_in(user)
    post session_path, params: { email: user.email, password: 'password123' }
  end

  describe 'GET /admin/resources' do
    it 'filters resources by status' do
      admin = create(:user, admin: true, email: 'admin-resource-status@example.com', password: 'password123')
      sign_in(admin)
      author = create(:user, email: 'resource-status-author@example.com').authors.first
      published_resource = create(:resource, name: 'Published item', author: author, status: :published)
      draft_resource = create(:resource, name: 'Draft item', author: author, status: :draft)
      archived_resource = create(:resource, name: 'Archived item', author: author, status: :archived)

      get admin_resources_path, params: { status: 'draft' }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(draft_resource.name, 'status', 'Draft', '1 resource found')
      expect(response.body).not_to include(published_resource.name, archived_resource.name)
      expect(Nokogiri::HTML(response.body).at_css('select[name="status"] option[selected]')&.[]('value')).to eq('draft')

      get admin_resources_path, params: { status: 'published' }

      expect(response.body).to include(published_resource.name)
      expect(response.body).not_to include(draft_resource.name, archived_resource.name)
    end

    it 'filters resources by parent phase and audience and sorts by creation date' do
      admin = create(:user, admin: true, email: 'admin-resource-index@example.com', password: 'password123')
      sign_in(admin)
      parent_phase = create(:phase, name: 'Research')
      sub_phase = create(:phase, name: 'Fieldwork', parent: parent_phase)
      other_phase = create(:phase, name: 'Publishing')
      matching_audience = create(:audience_type, name: 'Researchers')
      other_audience = create(:audience_type, name: 'Public')
      author = create(:user, email: 'admin-resource-filter-author@example.com').authors.first
      older_resource = create(:resource, name: 'Older Match', author: author)
      newer_resource = create(:resource, name: 'Newer Match', author: author)
      other_audience_resource = create(:resource, name: 'Other Audience', author: author)
      other_phase_resource = create(:resource, name: 'Other Phase', author: author)

      [ [ parent_phase, older_resource ], [ sub_phase, newer_resource ], [ sub_phase, other_audience_resource ], [ other_phase, other_phase_resource ] ].each do |phase, resource|
        create(:phase_resource, phase: phase, resource: resource)
      end
      [ older_resource, newer_resource ].each do |resource|
        create(:resource_audience_type, resource: resource, audience_type: matching_audience)
      end
      create(:resource_audience_type, resource: other_audience_resource, audience_type: other_audience)
      create(:resource_audience_type, resource: other_phase_resource, audience_type: matching_audience)
      older_resource.update_column(:created_at, 2.days.ago)
      newer_resource.update_column(:created_at, 1.day.ago)

      get admin_resources_path, params: {
        phase_id: parent_phase.id,
        audience_type_id: matching_audience.id,
        sort: 'created_at_asc'
      }

      expect(response).to have_http_status(:ok)
      expect(response.body.index(older_resource.name)).to be < response.body.index(newer_resource.name)
      expect(response.body).to include("#{parent_phase.name} / #{sub_phase.name}")
      expect(response.body).not_to include(other_audience_resource.name, other_phase_resource.name)
      expect(response.body).to include('phase_id', 'audience_type_id', 'created_at_asc', '2 resources found')
      expect(response.body).to include(new_admin_resource_path)
    end

    it 'shows only published or owned resources and gates actions by role' do
      owner = create(:user, email: 'resource-index-owner@example.com', password: 'password123')
      other_owner = create(:user, email: 'resource-index-other-owner@example.com')
      published_resource = create(:resource, name: 'Published resource', author: other_owner.authors.first, status: :published)
      own_draft = create(:resource, name: 'Owner draft', author: owner.authors.first, status: :draft)
      other_draft = create(:resource, name: 'Other private draft', author: other_owner.authors.first, status: :draft)
      sign_in(owner)

      get admin_resources_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(published_resource.name, own_draft.name)
      expect(response.body).not_to include(other_draft.name)
      expect(response.body).to include(edit_admin_resource_path(own_draft), resource_path(own_draft), resource_path(published_resource))
      expect(response.body).not_to include(edit_admin_resource_path(published_resource), new_admin_resource_path)
    end

    it 'shows the create action to admins' do
      admin = create(:user, admin: true, email: 'resource-index-admin@example.com', password: 'password123')
      sign_in(admin)

      get admin_resources_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(new_admin_resource_path)
    end

    it 'limits an unauthenticated index to published resources' do
      owner = create(:user, email: 'anonymous-resource-index-owner@example.com')
      published_resource = create(:resource, name: 'Public resource', author: owner.authors.first, status: :published)
      private_resource = create(:resource, name: 'Private resource', author: owner.authors.first, status: :draft)

      get admin_resources_path

      expect(response).to redirect_to(new_session_path)
      expect(response.body).not_to include(published_resource.name, private_resource.name)
    end

    it 'requires admin access to create a resource' do
      user = create(:user, email: 'resource-create-denied@example.com', password: 'password123')
      sign_in(user)

      get new_admin_resource_path

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'GET /admin/resources/:id/edit' do
    it 'shows available audience types and marks the resource audience selection' do
      owner = create(:user, email: 'resource-owner@example.com', password: 'password123')
      resource = create(:resource, author: owner.authors.first)
      phase = create(:phase, name: 'Resource Phase')
      create(:phase_resource, resource: resource, phase: phase)
      audience_type = create(:audience_type, name: 'Researchers')
      create(:resource_audience_type, resource: resource, audience_type: audience_type)
      sign_in(owner)

      get edit_admin_resource_path(resource)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Audience types', audience_type.name)
      expect(response.body).to include('PDF document', 'resource_pdf')
      expect(response.body).to include('name="resource[audience_type_ids][]"')
      expect(response.body).to include('selected="selected"')
      expect(response.body).to include('Associated phases', 'Choose a phase and optionally a sub-phase')
      expect(response.body).to include('Selected phases', phase.name, 'Remove')
      expect(response.body).to include('id="resource_phase_parent_id"')
      expect(response.body).to include('id="resource_phase_sub_phase_id"')
      phase_input = Nokogiri::HTML(response.body).at_css("input[name='resource[phase_ids][]'][value='#{phase.id}']")
      expect(phase_input).to be_present
    end
  end

  describe 'PATCH /admin/resources/:id' do
    it 'attaches a PDF document to the resource' do
      owner = create(:user, email: 'resource-pdf-update@example.com', password: 'password123')
      resource = create(:resource, author: owner.authors.first)
      sign_in(owner)

      Tempfile.create([ 'resource-document', '.pdf' ]) do |file|
        file.write("%PDF-1.4\n")
        file.rewind
        upload = Rack::Test::UploadedFile.new(file.path, 'application/pdf', original_filename: 'resource.pdf')

        patch admin_resource_path(resource), params: { resource: { pdf: upload } }
      end

      expect(response).to redirect_to(admin_resources_path)
      expect(resource.reload.pdf).to be_attached
      expect(resource.pdf.filename.to_s).to eq('resource.pdf')
    end

    it 'replaces the resource phase associations with the selected phases' do
      owner = create(:user, email: 'resource-phase-update@example.com', password: 'password123')
      resource = create(:resource, author: owner.authors.first)
      old_phase = create(:phase, name: 'Old Phase')
      new_phase = create(:phase, name: 'New Phase')
      create(:phase_resource, resource: resource, phase: old_phase)
      sign_in(owner)

      patch admin_resource_path(resource), params: {
        resource: { phase_ids: [ new_phase.id ] }
      }

      expect(response).to redirect_to(admin_resources_path)
      expect(resource.reload.phases).to contain_exactly(new_phase)
    end

    it 'associates multiple selected audience types with the resource' do
      owner = create(:user, email: 'resource-owner-update@example.com', password: 'password123')
      resource = create(:resource, author: owner.authors.first)
      audience_types = [
        create(:audience_type, name: 'Students'),
        create(:audience_type, name: 'Educators')
      ]
      sign_in(owner)

      patch admin_resource_path(resource), params: {
        resource: { audience_type_ids: audience_types.map(&:id) }
      }

      expect(response).to redirect_to(admin_resources_path)
      expect(resource.reload.audience_types).to match_array(audience_types)
    end
  end

  describe 'authorization' do
    it 'redirects unauthenticated users to sign in' do
      owner = create(:user, email: 'resource-auth-owner@example.com', password: 'password123')
      resource = create(:resource, author: owner.authors.first)

      get edit_admin_resource_path(resource)

      expect(response).to redirect_to(new_session_path)
    end

    it 'allows an admin to edit another user resource' do
      owner = create(:user, email: 'resource-admin-owner@example.com', password: 'password123')
      admin = create(:user, admin: true, email: 'resource-admin@example.com', password: 'password123')
      resource = create(:resource, author: owner.authors.first)
      sign_in(admin)

      get edit_admin_resource_path(resource)

      expect(response).to have_http_status(:ok)
    end

    it 'denies access to a user who does not own the resource' do
      owner = create(:user, email: 'resource-denied-owner@example.com', password: 'password123')
      other_user = create(:user, email: 'resource-denied-user@example.com', password: 'password123')
      resource = create(:resource, author: owner.authors.first)
      sign_in(other_user)

      get edit_admin_resource_path(resource)

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq('Access Denied.')
    end
  end
end
