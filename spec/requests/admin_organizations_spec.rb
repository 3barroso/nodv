require 'rails_helper'

RSpec.describe 'Admin::Organizations', type: :request do
  let(:organization) { create(:organization, slug: 'safehouse') }
  let(:org_admin) { create(:user, email: 'safehouse-admin@example.com', password: 'password123') }

  before do
    organization.org_users.create!(user: org_admin, admin: true)
    post session_path, params: { email: org_admin.email, password: 'password123' }
  end

  it 'renders an edit form with a Lexxy organization description field' do
    get edit_admin_organization_path(organization)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Organization description', 'lexxy-editor', "/admin/organizations/#{organization.id}/preview")
  end

  it 'creates the default organization phase structure without creating resources' do
    admin = create(:user, email: 'organization-creator@example.com', password: 'password123', admin: true)
    post session_path, params: { email: admin.email, password: 'password123' }

    get new_admin_organization_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('default set of organization phases')

    expect do
      post admin_organizations_path, params: {
        organization: {
          name: 'Community Support Center',
          slug: 'community-support',
          summary: 'Support for the local community.'
        }
      }
    end.to change(Organization, :count).by(1)

    created_organization = Organization.find_by!(slug: 'community-support')
    expect(response).to redirect_to(organization_root_path(created_organization.slug))
    expect(created_organization.phases.where(parent_id: nil).order(:position).pluck(:name)).to eq(
      OrganizationPhaseTemplate::PHASES.map { |phase| phase[:name] }
    )
    expect(created_organization.phases.where.not(parent_id: nil).count).to eq(16)
    expect(created_organization.resources).to be_empty
    expect(created_organization.phases.find_by!(name: 'Confidentiality & Privacy Policies').description)
      .to include('Plain-language privacy pledges')

    expect do
      OrganizationPhaseTemplate.call(created_organization)
    end.not_to change { created_organization.phases.count }
  end

  it 'saves the description as Action Text and redirects to the organization' do
    patch admin_organization_path(organization), params: {
      organization: {
        name: 'Safe House Center',
        slug: 'safehouse',
        summary: 'Support for survivors',
        description: '**Safety planning** and support.'
      }
    }

    expect(response).to redirect_to(organization_root_path('safehouse'))
    expect(organization.reload.description.body.to_plain_text).to include('**Safety planning** and support.')
    expect(organization.markdown_content).to include('<strong>Safety planning</strong>')
  end

  it 'renders Markdown in the organization description preview' do
    post preview_admin_organization_path(organization), params: { body: '**Preview heading**' },
      headers: { 'Accept' => 'text/vnd.turbo-stream.html' }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('<strong>Preview heading</strong>')
  end

  it 'renders the saved Action Text Markdown on the public organization page' do
    organization.update!(description: '**Public description**')

    get organization_root_path(organization.slug)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('<strong>Public description</strong>')
  end
end
