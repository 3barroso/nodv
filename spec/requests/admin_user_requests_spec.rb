require 'rails_helper'

RSpec.describe 'Admin::UserRequests', type: :request do
  def sign_in(user)
    post session_path, params: { email: user.email, password: 'password123' }
  end

  describe 'UserRequest creation flow' do
    it 'creates a user and links it to the request' do
      expect do
        post user_requests_path, params: {
          user_request: {
            email: 'new-user@example.com',
            password: 'password123',
            password_confirmation: 'password123',
            first_name: 'New',
            last_name: 'User',
            purpose: 'Access the system',
            reason: 'I need to contribute'
          }
        }
      end.to change(UserRequest, :count).by(1).and change(User, :count).by(1)

      request = UserRequest.last
      expect(request.created_user).to be_present
      expect(request.created_user.email).to eq('new-user@example.com')
      expect(response).to have_http_status(:redirect)
    end

    it 'links an existing user to the request after create' do
      existing_user = create(:user, email: 'existing-user@example.com')

      request = UserRequest.new(
        email: 'existing-user@example.com',
        first_name: 'Existing',
        last_name: 'User',
        purpose: 'Access the system',
        reason: 'I need to contribute'
      )

      request.save!(validate: false)
      request.reload

      expect(request.created_user).to eq(existing_user)
    end
  end
  describe 'GET /admin/user_requests' do
    it 'shows pending requests and metrics to admin' do
      create_list(:user_request, 2, reviewed: false)
      create(:user_request, reviewed: true, approved: true)

      admin = create(:user, admin: true, email: 'admin@example.com', password: 'password123')
      sign_in(admin)

      get admin_user_requests_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Total requests')
      expect(response.body).to include('Approved')
    end
  end

  describe 'GET /admin/user_requests/:id/edit' do
    it 'renders owner edit when current session user matches request email' do
      owner = create(:user, email: 'owner@example.com', password: 'password123')
      req = create(:user_request, email: owner.email)
      sign_in(owner)

      get edit_admin_user_request_path(req)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Edit your request')
    end

    it 'renders reviewer edit when current_user is admin' do
      admin = create(:user, admin: true, email: 'admin2@example.com', password: 'password123')
      sign_in(admin)

      req = create(:user_request, email: 'someone@example.com')

      get edit_admin_user_request_path(req)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Review user request')
    end
  end

  describe 'PATCH /admin/user_requests/:id' do
    it 'allows an admin to approve and review a request' do
      admin = create(:user, admin: true, email: 'request-reviewer@example.com', password: 'password123')
      request = create(:user_request, email: 'request-to-approve@example.com', submitted: true)
      sign_in(admin)

      patch admin_user_request_path(request), params: {
        user_request: { approved: '1', reviewed: '1', rejection_reason: '' }
      }

      expect(response).to redirect_to(admin_user_request_path(request))
      expect(request.reload).to be_approved
      expect(request.reviewed_by).to eq(admin)
    end

    it 'allows an admin to reject a request with a reason' do
      admin = create(:user, admin: true, email: 'request-rejector@example.com', password: 'password123')
      request = create(:user_request, email: 'request-to-reject@example.com', submitted: true)
      sign_in(admin)

      patch admin_user_request_path(request), params: {
        user_request: { approved: '0', reviewed: '1', rejection_reason: 'Does not meet the requirements' }
      }

      expect(response).to redirect_to(admin_user_request_path(request))
      expect(request.reload).to be_rejected
      expect(request.rejection_reason).to eq('Does not meet the requirements')
      expect(request.reviewed_by).to eq(admin)
    end

    it 'allows the owner to update their request details' do
      owner = create(:user, email: 'request-owner@example.com', password: 'password123')
      request = create(:user_request, email: owner.email, submitted: true)
      sign_in(owner)

      patch admin_user_request_path(request), params: {
        user_request: { first_name: 'Updated', purpose: 'Updated purpose', reason: 'Updated reason' }
      }

      expect(response).to redirect_to(admin_user_request_path(request))
      expect(request.reload.first_name).to eq('Updated')
    end

    it 'denies another user access to the request' do
      owner = create(:user, email: 'request-owner-denied@example.com', password: 'password123')
      other = create(:user, email: 'request-unrelated@example.com', password: 'password123')
      request = create(:user_request, email: owner.email)
      sign_in(other)

      patch admin_user_request_path(request), params: {
        user_request: { first_name: 'Unauthorized' }
      }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq('Access denied.')
      expect(request.reload.first_name).not_to eq('Unauthorized')
    end
  end
end
