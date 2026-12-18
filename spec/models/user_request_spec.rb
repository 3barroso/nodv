require 'rails_helper'

RSpec.describe UserRequest, type: :model do
  it 'requires an organization and allows pending requests for the same email at different organizations' do
    first_organization = create(:organization)
    second_organization = create(:organization)
    create(:user_request, organization: first_organization, email: 'same@example.com')

    request_for_another_org = build(:user_request, organization: second_organization, email: 'same@example.com')
    request_without_org = build(:user_request, organization: nil)

    expect(request_for_another_org).to be_valid
    expect(request_without_org).not_to be_valid
  end

  it 'does not create an account when a membership request is submitted' do
    request = build(:user_request, email: 'request-only@example.com')

    expect { request.save! }.not_to change(User, :count)
    expect(request.created_user).to be_nil
  end
end
