require 'rails_helper'

RSpec.describe 'User request new flow', type: :request do
  it 'shows the membership request form scoped to the selected organization' do
    organization = create(:organization, name: 'Safe House Center')

    get join_organization_path(organization.slug)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Join #{organization.name}")
  end
end
