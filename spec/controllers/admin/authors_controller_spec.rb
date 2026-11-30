require 'rails_helper'

RSpec.describe 'Admin::Authors', type: :request do
  def sign_in(user)
    post session_path, params: { email: user.email, password: 'password123' }
  end

  describe 'GET /admin/authors/:id' do
    it 'renders an author and its resources for an admin' do
      admin = create(:user, email: 'author-admin@example.com', password: 'password123', admin: true)
      author = create(:author, user: admin, pen_name: 'Test Author')
      resource = create(:resource, author: author, name: 'Example Resource', status: :published)
      sign_in(admin)

      get admin_author_path(author)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Test Author', 'Example Resource')
      expect(resource.author).to eq(author)
    end

    it 'does not allow one user to view another user author' do
      owner = create(:user, email: 'author-owner@example.com', password: 'password123')
      other = create(:user, email: 'author-other@example.com', password: 'password123')
      author = owner.authors.first
      author.update!(pen_name: 'Private Author')
      sign_in(other)

      get admin_author_path(author)

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq('Access Denied.')
    end
  end
end
