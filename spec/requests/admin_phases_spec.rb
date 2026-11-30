require 'rails_helper'

RSpec.describe 'Admin::Phases', type: :request do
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
  end
end
