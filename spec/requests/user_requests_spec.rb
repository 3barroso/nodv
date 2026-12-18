require 'rails_helper'

RSpec.describe 'User requests', type: :request do
  it 'creates an organization join request without creating an account' do
    organization = create(:organization)

    expect do
      post join_organization_path(organization.slug), params: {
        user_request: {
          email: 'applicant@example.com',
          first_name: 'Ada',
          last_name: 'Lovelace',
          purpose: 'Access the platform',
          reason: 'I want to contribute resources'
        }
      }
    end.to change(UserRequest, :count).by(1).and change(User, :count).by(0)

    request = UserRequest.last
    expect(request.organization).to eq(organization)
    expect(request).to be_pending
    expect(response).to redirect_to(organization_root_path(organization.slug))
  end
end
