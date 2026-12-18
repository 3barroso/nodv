require 'rails_helper'

RSpec.describe Resource, type: :model do
  describe 'publishing validation' do
    let(:user) { create(:user) }
    let(:author) { user.authors.first }

    context 'when the resource is a draft' do
      it 'can save the resource without a name' do
        resource = build(:resource, author: author, status: :draft, name: "")
        expect(resource.name).to be_empty
        expect(resource).to be_valid
      end
    end

    context 'when publishing the resource' do
      it 'requires a name' do
        resource = build(:resource, author: author, status: :draft, name: "")
        resource.status = :published

        expect(resource).not_to be_valid
        expect(resource.errors[:name]).to include("Resources require a name")
      end

      it 'requires a user with managing permissions' do
        resource = build(:resource, author: author, status: :draft)
        resource.status = :published

        expect(resource).not_to be_valid
      end
    end

    it 'requires an admin publisher when publishing a global resource' do
      user = create(:user)
      resource = build(:resource, author: user.authors.first, status: :draft, publisher: user)
      resource.status = :published

      expect(resource).not_to be_valid
      expect(resource.errors[:published_by_id]).to include("must be an admin or an administrator of the owning organization")
    end

    it 'allows an organization admin to publish an organization resource' do
      organization = create(:organization)
      publisher = create(:user, email: 'organization-publisher@example.com')
      organization.org_users.create!(user: publisher, admin: true)
      author = create(:user, email: 'organization-resource-author@example.com').authors.first

      resource = build(:resource, author: author, organization: organization, publisher: publisher, status: :draft)
      resource.status = :published

      expect(resource).to be_valid
    end

    it 'rejects phases owned by a different organization' do
      organization = create(:organization)
      other_organization = create(:organization)
      author = create(:user, email: 'phase-owner-resource-author@example.com').authors.first
      resource = create(:resource, organization: organization, author: author)
      resource.phases << create(:phase, organization: other_organization)

      expect(resource).not_to be_valid
      expect(resource.errors[:phases]).to include("must belong to the resource's organization")
    end
  end

  describe '#manageable_by?' do
    it 'allows organization admins to manage resources linked to their organization' do
      organization = create(:organization)
      org_admin = create(:user)
      organization.org_users.create!(user: org_admin, admin: true)
      owner = create(:user, email: 'resource-policy-owner@example.com')
      resource = create(:resource, author: owner.authors.first, organization: organization)
      outsider = create(:user, email: 'resource-policy-outsider@example.com')

      expect(resource.manageable_by?(org_admin)).to be(true)
      expect(resource.manageable_by?(outsider)).to be(false)
    end

    it 'allows the original author to manage their organization resource' do
      organization = create(:organization)
      author_user = create(:user)
      organization.org_users.create!(user: author_user)
      resource = create(:resource, author: author_user.authors.first, organization: organization)

      expect(resource.manageable_by?(author_user)).to be(true)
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
