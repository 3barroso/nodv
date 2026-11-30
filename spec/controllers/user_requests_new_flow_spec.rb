require 'rails_helper'

RSpec.describe 'User request new flow', type: :request do
  it 'creates a new draft from a rejected submitted request' do
    user = create(:user, email: 'remake-request@example.com', password: 'password123')
    create(:user_request, email: user.email, submitted: true, reviewed: true, approved: false)
    post session_path, params: { email: user.email, password: 'password123' }

    get new_user_request_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Request access')
  end

  it 'redirects to the request status when a submitted request is pending review' do
    user = create(:user, email: 'pending-request@example.com', password: 'password123')
    pending_request = create(:user_request, email: user.email, submitted: true, reviewed: false)
    post session_path, params: { email: user.email, password: 'password123' }

    get new_user_request_path

    expect(response).to redirect_to(admin_user_request_path(pending_request))
  end
end
