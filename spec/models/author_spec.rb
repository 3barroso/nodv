require 'rails_helper'

RSpec.describe Author, type: :model do
  describe 'creation restrictions' do
    let(:user) { create(:user, email: 'author-restriction@example.com') }

    context 'when the user is unapproved' do
      it 'prevents creating another author' do
        second_author = user.authors.build(pen_name: 'Second Author')

        expect(user.authors.count).to eq(1)
        expect(second_author.save).to be(false)
        expect(second_author.errors[:base]).to include('You must have an approved account to create more than one author')
      end
    end

    context 'when the user is approved' do
      before do
        create(:user_request, created_user: user, submitted: true, reviewed: true, approved: true)
      end

      it 'allows creating another author' do
        second_author = user.authors.build(pen_name: 'Second Author')

        expect(user.approved_user_request?).to be(true)
        expect(second_author.save).to be(true)
        expect(user.authors.count).to eq(2)
      end
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, email: 'author-admin@example.com', admin: true) }

      it 'allows creating another author without an approval request' do
        second_author = user.authors.build(pen_name: 'Admin Second')

        expect(second_author.save).to be(true)
        expect(user.authors.count).to eq(2)
      end
    end
  end
end
