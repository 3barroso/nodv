require 'rails_helper'

RSpec.describe 'Admin::Resources', type: :request do
  def sign_in(user)
    post session_path, params: { email: user.email, password: 'password123' }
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
