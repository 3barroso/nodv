require 'rails_helper'

RSpec.describe 'Authors', type: :request do
  it 'shows published resources using summaries, audiences, and linked phases' do
    owner = create(:user, email: 'public-author-page@example.com')
    author = owner.authors.first
    resource = create(:resource, author: author, name: 'Public guide', summary: 'Public summary', status: :published)
    resource.update!(description: 'Private implementation details')
    audience = create(:audience_type, name: 'Families')
    phase = create(:phase, name: 'Getting started')
    create(:resource_audience_type, resource: resource, audience_type: audience)
    create(:phase_resource, resource: resource, phase: phase)
    create(:resource, author: author, name: 'Draft guide', status: :draft)

    get author_path(author)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Public guide', 'Public summary', 'Families', phase_path(phase))
    expect(response.body).not_to include('Private implementation details', 'Draft guide', 'Edit author', 'Edit resource')
  end
end
