require 'rails_helper'

RSpec.describe Resource, type: :model do
  describe 'publishing validation' do
    it 'is invalid to publish when the author\'s user is not approved' do
      user = create(:user)
      author = user.authors.first

      resource = build(:resource, author: author, status: :draft)
      resource.status = :published

      expect(resource).not_to be_valid
      expect(resource.errors[:status]).to include("cannot be set to published: owning user has not been approved")
    end

    it 'is valid to publish when the author\'s user has an approved request' do
      user = create(:user)
      create(:user_request, created_user: user, submitted: true, approved: true)
      author = create(:author, user: user)

      resource = build(:resource, author: author, status: :draft)
      resource.status = :published

      expect(resource).to be_valid
    end
  end

  describe '#manageable_by?' do
    it 'allows organization admins to manage resources linked to their organization' do
      organization = create(:organization)
      org_admin = create(:user)
      organization.org_users.create!(user: org_admin, admin: true)
      owner = create(:user, email: 'resource-policy-owner@example.com')
      resource = create(:resource, author: owner.authors.first)
      organization.resources << resource

      expect(resource.manageable_by?(org_admin, organization: organization)).to be(true)
      expect(resource.manageable_by?(org_admin)).to be(false)
    end

    it 'allows the original author to manage their organization resource' do
      organization = create(:organization)
      author_user = create(:user)
      organization.org_users.create!(user: author_user)
      resource = create(:resource, author: author_user.authors.first)
      organization.resources << resource

      expect(resource.manageable_by?(author_user, organization: organization)).to be(true)
    end
  end

  describe '#markdown_content' do
    it 'renders the Action Text plain-text body as Markdown' do
      resource = Resource.new
      resource.description = "## Frequently asked questions & support\n\n**Important** details."

      expect(resource.markdown_content).to include('<h2>Frequently asked questions &amp; support</h2>')
      expect(resource.markdown_content).to include('<strong>Important</strong>')
      expect(resource.markdown_content).not_to include('**Important**')
    end

    it 'preserves formatting saved by the rich-text editor' do
      resource = Resource.new
      resource.description = '<p><strong>Important</strong> details.</p>'

      expect(resource.markdown_content).to include('<strong>Important</strong>')
    end
  end
end
