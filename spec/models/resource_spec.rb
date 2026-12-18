require 'rails_helper'

RSpec.describe Resource, type: :model do
  describe 'publishing validation' do
    let(:author_user) { create(:user, email: 'resource-spec-author@example.com') }
    let(:author) { author_user.authors.first }

    context 'when the resource is a draft without a name' do
      let(:resource) { build(:resource, author: author, status: :draft, name: '') }

      it 'is valid' do
        expect(resource).to be_valid
      end
    end

    context 'when publishing the resource' do
      let(:resource) { build(:resource, author: author, publisher: author_user, status: :draft) }

      before do
        resource.status = :published
      end

      context 'with no name' do
        let(:resource) { build(:resource, author: author, publisher: author_user, status: :draft, name: '') }

        it 'is invalid and adds a name error' do
          expect(resource).not_to be_valid
          expect(resource.errors[:name]).to include('Resources require a name')
        end
      end

      context 'with an unprivileged publisher for a global resource' do
        it 'is invalid' do
          expect(resource).not_to be_valid
          expect(resource.errors[:published_by_id]).to include('must be an admin or an administrator of the owning organization')
        end
      end

      context 'with an organization admin publisher' do
        let(:organization) { create(:organization) }
        let(:publisher) { create(:user, email: 'organization-publisher@example.com') }
        let(:membership) { organization.org_users.create!(user: publisher, admin: true) }
        let(:resource) do
          build(:resource, author: author, organization: organization, publisher: publisher, status: :draft)
        end

        before do
          membership
          resource.status = :published
        end

        it 'is valid' do
          expect(resource).to be_valid
        end
      end
    end

    context 'when phase ownership is checked' do
      let(:organization) { create(:organization) }
      let(:other_organization) { create(:organization) }
      let(:author) { create(:user, email: 'phase-owner-resource-author@example.com').authors.first }
      let(:resource) { create(:resource, organization: organization, author: author) }
      let(:foreign_phase) { create(:phase, organization: other_organization) }

      context 'when a phase belongs to another organization' do
        before do
          resource.phases << foreign_phase
        end

        it 'is invalid' do
          expect(resource).not_to be_valid
          expect(resource.errors[:phases]).to include("must belong to the resource's organization")
        end
      end
    end
  end

  describe '#manageable_by?' do
    let(:organization) { create(:organization) }
    let(:owner) { create(:user, email: 'resource-policy-owner@example.com') }
    let(:resource) { create(:resource, author: owner.authors.first, organization: organization) }

    context 'when the user is an organization admin' do
      let(:user) { create(:user, email: 'resource-policy-admin@example.com') }
      let(:membership) { organization.org_users.create!(user: user, admin: true) }

      it 'allows the user to manage the resource' do
        membership

        expect(resource.manageable_by?(user)).to be(true)
      end
    end

    context 'when the user is the resource author' do
      it 'allows the user to manage the resource' do
        expect(resource.manageable_by?(owner)).to be(true)
      end
    end

    context 'when the user is not the author or organization admin' do
      let(:user) { create(:user, email: 'resource-policy-outsider@example.com') }

      it 'does not allow the user to manage the resource' do
        expect(resource.manageable_by?(user)).to be(false)
      end
    end
  end

  describe '#markdown_content' do
    context 'when content is plain text containing Markdown' do
      let(:resource) { build(:resource, description: "## Frequently asked questions & support\n\n**Important** details.") }

      it 'renders the formatting as HTML' do
        expect(resource.markdown_content).to include('<h2>Frequently asked questions &amp; support</h2>')
        expect(resource.markdown_content).to include('<strong>Important</strong>')
        expect(resource.markdown_content).not_to include('**Important**')
      end
    end

    context 'when content is already formatted HTML' do
      let(:resource) { build(:resource, description: '<p><strong>Important</strong> details.</p>') }

      it 'preserves the formatting' do
        expect(resource.markdown_content).to include('<strong>Important</strong>')
      end
    end
  end
end
