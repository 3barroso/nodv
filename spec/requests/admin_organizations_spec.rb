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
