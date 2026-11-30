require 'rails_helper'

RSpec.describe 'Sessions', type: :request do
  describe 'GET /session/new' do
    it 'renders the sign-in form' do
      get new_session_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Sign in')
      expect(response.body).to include('Forgot password?')
    end
  end

  describe 'POST /session' do
    it 'starts a session for a valid user' do
      user = create(:user, email: 'signin@example.com', password: 'password123')

      expect do
        post session_path, params: { email: user.email, password: 'password123' }
      end.to change(Session, :count).by(1)

      expect(response).to redirect_to(root_path)
      expect(Session.where(user: user)).to exist
    end

    it 'rejects invalid credentials without starting a session' do
      create(:user, email: 'signin-invalid@example.com', password: 'password123')

      expect do
        post session_path, params: { email: 'signin-invalid@example.com', password: 'wrong-password' }
      end.not_to change(Session, :count)

      expect(response).to redirect_to(new_session_path)
      expect(flash[:alert]).to eq('Try another email address or password.')
    end
  end

  describe 'DELETE /session' do
    it 'terminates the current session' do
      user = create(:user, email: 'signout@example.com', password: 'password123')
      post session_path, params: { email: user.email, password: 'password123' }

      expect do
        delete session_path
      end.to change(Session, :count).by(-1)

      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to eq('You have been logged out.')
    end
  end
end
