require 'rails_helper'

RSpec.describe 'Passwords', type: :request do
  describe 'GET /passwords/new' do
    it 'renders the password reset request form' do
      get new_password_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Forgot your password?')
    end
  end

  describe 'POST /passwords' do
    it 'queues reset instructions for an existing user' do
      user = create(:user, email: 'reset@example.com', password: 'password123')

      expect do
        post passwords_path, params: { email: user.email }
      end.to have_enqueued_mail(PasswordsMailer, :reset)

      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to include('Password reset instructions sent')
    end

    it 'responds neutrally when the email is unknown' do
      expect do
        post passwords_path, params: { email: 'unknown-reset@example.com' }
      end.not_to have_enqueued_mail

      expect(response).to redirect_to(new_session_path)
      expect(flash[:notice]).to include('Password reset instructions sent')
    end
  end

  describe 'GET /passwords/:token/edit' do
    it 'renders the reset form for a valid token' do
      user = create(:user, email: 'reset-valid@example.com', password: 'password123')

      get edit_password_path(user.password_reset_token)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Update your password')
    end

    it 'rejects an invalid reset token' do
      get edit_password_path('invalid-token')

      expect(response).to redirect_to(new_password_path)
      expect(flash[:alert]).to eq('Password reset link is invalid or has expired.')
    end
  end

  describe 'PATCH /passwords/:token' do
    it 'updates the password and destroys existing sessions' do
      user = create(:user, email: 'reset-update@example.com', password: 'password123')
      old_session = user.sessions.create!(user_agent: 'Old browser', ip_address: '127.0.0.1')

      patch password_path(user.password_reset_token), params: {
        password: 'new-password123',
        password_confirmation: 'new-password123'
      }

      expect(response).to redirect_to(new_session_path)
      expect(user.reload.authenticate('new-password123')).to eq(user)
      expect(Session.exists?(old_session.id)).to be(false)
    end

    it 'rejects mismatched password confirmation' do
      user = create(:user, email: 'reset-mismatch@example.com', password: 'password123')
      token = user.password_reset_token

      patch password_path(token), params: {
        password: 'new-password123',
        password_confirmation: 'different-password'
      }

      expect(response).to redirect_to(edit_password_path(token))
      expect(flash[:alert]).to eq('Passwords did not match.')
      expect(user.reload.authenticate('password123')).to eq(user)
    end
  end
end
