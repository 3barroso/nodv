require 'rails_helper'

RSpec.describe 'User request creation', type: :request do
  it 'allows a signed-in user with the same email to submit a new request' do
    user = create(:user, email: 'same-request@example.com', password: 'password123')
    post session_path, params: { email: user.email, password: 'password123' }

    expect do
      post user_requests_path, params: {
        user_request: {
          email: user.email,
          password: 'password123',
          password_confirmation: 'password123',
          first_name: 'Signed',
          last_name: 'In',
          purpose: 'Access the system',
          reason: 'I need access'
        }
      }
    end.to change(UserRequest, :count).by(1)

    expect(response).to redirect_to(root_path)
    expect(UserRequest.last.created_user).to eq(user)
  end

  it 'redirects an unauthenticated existing user to login with a neutral notice' do
    create(:user, email: 'existing-request@example.com', password: 'password123')

    expect do
      post user_requests_path, params: {
        user_request: {
          email: 'existing-request@example.com',
          password: 'password123',
          password_confirmation: 'password123',
          first_name: 'Anon',
          last_name: 'Visitor',
          purpose: 'Access',
          reason: 'I need access'
        }
      }
    end.not_to change(UserRequest, :count)

    expect(response).to redirect_to(new_session_path)
    expect(flash[:notice]).to match(/System is processing your request/)
  end
end
