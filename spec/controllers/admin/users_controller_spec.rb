require 'rails_helper'

RSpec.describe 'Admin::Users', type: :request do
  def sign_in(user)
    post session_path, params: { email: user.email, password: 'password123' }
  end

  describe 'GET /admin/users/:id' do
    it 'renders the current user profile with author and resource counts' do
      user = create(:user, email: 'profile-owner@example.com', password: 'password123')
      author = user.authors.first
      author.update!(pen_name: 'Author One')
      create(:resource, author: author, name: 'First Resource', status: :published)
      create(:resource, author: author, name: 'Second Resource', status: :draft)
      sign_in(user)

      get admin_user_path(user)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('User profile', 'Authors', 'Resources', '2')
      expect(response.body).to include('Author One')
      expect(response.body).to include('2 resources')
    end

    it 'does not allow a regular user to view another profile' do
      viewer = create(:user, email: 'profile-viewer@example.com', password: 'password123')
      other = create(:user, email: 'profile-other@example.com', password: 'password123')
      sign_in(viewer)

      get admin_user_path(other)

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq('Access Denied.')
    end
  end

  describe 'PATCH /admin/users/:id' do
    it 'updates the current user profile' do
      user = create(:user, email: 'profile-update@example.com', password: 'password123')
      sign_in(user)

      patch admin_user_path(user), params: {
        user: { email: 'updated-profile@example.com' }
      }

      expect(response).to redirect_to(admin_user_path(user))
      expect(user.reload.email).to eq('updated-profile@example.com')
    end
  end
end
