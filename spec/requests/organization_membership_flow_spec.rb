require 'rails_helper'

RSpec.describe 'Organization membership flow', type: :request do
  def sign_in(user)
    post session_path, params: { email: user.email, password: 'password123' }
  end

  it 'allows an organization admin to approve a request and create an invite' do
    organization = create(:organization)
    admin = create(:user, email: 'org-admin@example.com', password: 'password123')
    organization.org_users.create!(user: admin, admin: true)
    request = create(:user_request, organization: organization, email: 'invitee@example.com')
    sign_in(admin)

    expect do
      patch user_request_path(request), params: {
        user_request: { approved: '1' }
      }
    end.to change(OrgInvitation, :count).by(1)

    invitation = OrgInvitation.last
    expect(invitation.email).to eq(request.email)
    expect(invitation.user_request).to eq(request)
    expect(response).to redirect_to(user_request_path(request))

    get user_request_path(request)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("#{request.first_name} #{request.last_name}", org_invitation_url(OrgInvitation.last.token))

    get organization_user_requests_path(organization.slug)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(request.email)

    get organization_invitations_path(organization.slug)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(request.email)
  end

  it 'creates the invited account and links it to the organization on acceptance' do
    organization = create(:organization)
    inviter = create(:user, email: 'inviter@example.com')
    invitation = create(:org_invitation, organization: organization, invited_by: inviter, email: 'new-member@example.com')

    expect do
      post accept_org_invitation_path(invitation.token), params: {
        password: 'password123',
        password_confirmation: 'password123'
      }
    end.to change(User, :count).by(1)

    member = User.find_by!(email: invitation.email)
    expect(organization.users).to include(member)
    expect(invitation.reload.accepted_at).to be_present
    expect(response).to redirect_to(organization_root_path(organization.slug))
  end

  it 'rejects invitation acceptance for an email that does not match the invite' do
    organization = create(:organization)
    inviter = create(:user, email: 'invite-mismatch-owner@example.com')
    invitation = create(:org_invitation, organization: organization, invited_by: inviter, email: 'target@example.com')
    member = create(:user, email: 'different@example.com', password: 'password123')
    sign_in(member)

    expect do
      post accept_org_invitation_path(invitation.token)
    end.not_to change(OrgUser, :count)

    expect(response).to redirect_to(root_path)
  end

  it 'does not create an account when the invitation password is too short' do
    organization = create(:organization)
    inviter = create(:user, email: 'short-password-inviter@example.com')
    invitation = create(:org_invitation, organization: organization, invited_by: inviter, email: 'short-password@example.com')

    expect do
      post accept_org_invitation_path(invitation.token), params: {
        password: 'short',
        password_confirmation: 'short'
      }
    end.not_to change(User, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('must be at least 8 characters')
  end
end
