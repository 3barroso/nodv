require 'rails_helper'

RSpec.describe 'Admin::Phases', type: :request do
  describe 'GET /admin/phases' do
    it 'filters phase trees and resources by resource status' do
      admin = create(:user, admin: true, email: 'phase-status-admin@example.com', password: 'password123')
      post session_path, params: { email: admin.email, password: 'password123' }
      author = create(:user, email: 'phase-status-author@example.com').authors.first

      [
        [ 'Published Phase', 'Published Resource', :published ],
        [ 'Draft Phase', 'Draft Resource', :draft ],
        [ 'Archived Phase', 'Archived Resource', :archived ]
      ].each do |phase_name, resource_name, status|
        phase = create(:phase, name: phase_name)
        resource = create(:resource, name: resource_name, author: author, status: status)
        create(:phase_resource, phase: phase, resource: resource)
      end

      get admin_phases_path, params: { resource_status: 'published' }

      expect(response).to have_http_status(:ok)
      phase_list = Nokogiri::HTML(response.body).at_css('#admin_phases_list').text
      expect(phase_list).to include('Published Phase', 'Published Resource')
      expect(phase_list).not_to include('Draft Phase', 'Draft Resource', 'Archived Phase', 'Archived Resource')
      expect(response.body).to include('resource_status', 'Published')
      expect(response.body).to include('1 resource found')
    end

    it 'filters phase trees by audience and sorts the matching roots' do
      admin = create(:user, admin: true, email: 'phase-filter-admin@example.com', password: 'password123')
      post session_path, params: { email: admin.email, password: 'password123' }

      alpha_phase = create(:phase, name: 'Alpha Phase')
      zulu_phase = create(:phase, name: 'Zulu Phase')
      matching_sub_phase = create(:phase, name: 'Matching Sub-Phase', parent: zulu_phase)
      hidden_phase = create(:phase, name: 'Hidden Phase')
      matching_audience = create(:audience_type, name: 'Matching Audience')
      other_audience = create(:audience_type, name: 'Other Audience')
      author = create(:user, email: 'phase-filter-author@example.com').authors.first

      [
        [ alpha_phase, 'Alpha Matching Resource', matching_audience ],
        [ alpha_phase, 'Alpha Hidden Resource', other_audience ],
        [ matching_sub_phase, 'Nested Matching Resource', matching_audience ],
        [ hidden_phase, 'Hidden Phase Resource', other_audience ]
      ].each do |phase, resource_name, audience_type|
        resource = create(:resource, name: resource_name, author: author)
        create(:phase_resource, phase: phase, resource: resource)
        create(:resource_audience_type, resource: resource, audience_type: audience_type)
      end

      get admin_phases_path, params: { audience_type_id: matching_audience.id, sort: 'name_asc' }

      expect(response).to have_http_status(:ok)
      expect(response.body.index(alpha_phase.name)).to be < response.body.index(zulu_phase.name)
      phase_list = Nokogiri::HTML(response.body).at_css('#admin_phases_list').text
      expect(phase_list).to include(matching_sub_phase.name, 'Alpha Matching Resource', 'Nested Matching Resource')
      expect(phase_list).not_to include(hidden_phase.name, 'Alpha Hidden Resource', 'Hidden Phase Resource')
      expect(response.body).to include('Filter phases', 'audience_type_id', 'name_asc')

      get admin_phases_path, params: { audience_type_id: matching_audience.id, sort: 'position' }

      expect(Nokogiri::HTML(response.body).at_css('#toggle-order-mode')).to be_nil
    end

    it 'shows phase and resource details with management controls' do
      admin = create(:user, admin: true, email: 'phase-index-admin@example.com', password: 'password123')
      post session_path, params: { email: admin.email, password: 'password123' }
      phase = create(:phase, name: 'Detailed Phase', summary: 'Phase summary', description: 'Phase description')
      author = create(:user, email: 'phase-resource-author@example.com').authors.first
      resource = create(:resource, name: 'Detailed Resource', summary: 'Resource summary', author: author)
      audience_type = create(:audience_type, name: 'Educators')
      create(:phase_resource, phase: phase, resource: resource)
      create(:resource_audience_type, resource: resource, audience_type: audience_type)

      get admin_phases_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Phase summary', 'Phase description', 'Resource summary', 'Educators')
      expect(response.body).to include(edit_admin_phase_path(phase), edit_admin_resource_path(resource), new_admin_phase_path(parent_id: phase.id))
    end
  end

  describe 'GET /admin/phases/:id/edit' do
    it 'renders the phase edit form without a CSP that blocks eval' do
      admin = create(:user, admin: true, email: 'phase-editor@example.com', password: 'password123')
      post session_path, params: { email: admin.email, password: 'password123' }
      phase = create(:phase, name: 'Editable Phase')

      get edit_admin_phase_path(phase)

      expect(response).to have_http_status(:ok)
      expect(response.headers['Content-Security-Policy']).to be_nil
      expect(response.headers['Content-Security-Policy-Report-Only']).to be_nil

      document = Nokogiri::HTML(response.body)
      %w[admin_phase_name admin_phase_summary admin_phase_description].each do |control_id|
        expect(document.at_css("label[for='#{control_id}']")).to be_present
        expect(document.at_css("##{control_id}")).to be_present
      end
    end
  end

  describe 'authorization' do
    it 'redirects unauthenticated users to sign in' do
      phase = create(:phase, name: 'Protected Phase')

      get edit_admin_phase_path(phase)

      expect(response).to redirect_to(new_session_path)
    end

    it 'redirects authenticated non-admin users to the root page' do
      user = create(:user, email: 'phase-user@example.com', password: 'password123')
      post session_path, params: { email: user.email, password: 'password123' }
      phase = create(:phase, name: 'Protected Phase')

      get edit_admin_phase_path(phase)

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq('Access denied. Admins only.')
    end

    it 'allows an admin to edit a phase' do
      admin = create(:user, admin: true, email: 'phase-admin@example.com', password: 'password123')
      post session_path, params: { email: admin.email, password: 'password123' }
      phase = create(:phase, name: 'Editable Phase')

      get edit_admin_phase_path(phase)

      expect(response).to have_http_status(:ok)
    end

    it 'allows only admins to create public phases' do
      user = create(:user, email: 'phase-creator@example.com', password: 'password123')
      post session_path, params: { email: user.email, password: 'password123' }

      expect do
        post admin_phases_path, params: { phase: { name: 'Unauthorized Public Phase' } }
      end.not_to change(Phase, :count)
      expect(response).to redirect_to(root_path)

      admin = create(:user, admin: true, email: 'public-phase-admin@example.com', password: 'password123')
      post session_path, params: { email: admin.email, password: 'password123' }
      expect do
        post admin_phases_path, params: { phase: { name: 'Authorized Public Phase' } }
      end.to change(Phase, :count).by(1)
      expect(Phase.find_by!(name: 'Authorized Public Phase').organization_id).to be_nil
    end
  end
end
