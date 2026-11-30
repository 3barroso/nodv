require 'rails_helper'

RSpec.describe 'Admin::Phases', type: :request do
  before do
    allow_any_instance_of(ApplicationController).to receive(:require_authentication).and_return(true)
  end

  describe 'GET /admin/phases/:id/edit' do
    it 'renders the phase edit form without a CSP that blocks eval' do
      admin = create(:user, admin: true, email: 'phase-editor@example.com')
      phase = create(:phase, name: 'Editable Phase')
      allow_any_instance_of(Admin::PhasesController).to receive(:current_user).and_return(admin)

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
end
