require 'rails_helper'

RSpec.describe 'User request creation', type: :request do
  it 'prefills the signed-in email and lets the user request organization membership' do
    organization = create(:organization)
    user = create(:user, email: 'same-request@example.com', password: 'password123')
    post session_path, params: { email: user.email, password: 'password123' }

    get join_organization_path(organization.slug)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(user.email, organization.name)
  end
end
