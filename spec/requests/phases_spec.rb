require 'rails_helper'

RSpec.describe 'Phases', type: :request do
  describe 'GET /phases' do
    it 'lists only public phases and their public sub-phases' do
      organization = create(:organization)
      public_phase = create(:phase, name: 'Public Phase')
      public_sub_phase = create(:phase, name: 'Public Sub-Phase', parent: public_phase)
      organization_phase = create(:phase, name: 'Organization Phase', organization: organization)
      create(:phase, name: 'Organization Sub-Phase', parent: organization_phase, organization: organization)

      get phases_path

      expect(response).to have_http_status(:ok)
      phase_list = Nokogiri::HTML(response.body).at_css('#phase_sections_list').text
      expect(phase_list).to include(public_phase.name, public_sub_phase.name)
      expect(phase_list).not_to include(organization_phase.name, 'Organization Sub-Phase')
    end

    it 'lists phases by position with published resources under parents and sub-phases' do
      first_phase = create(:phase, name: 'Zulu First Phase')
      sub_phase = create(:phase, name: 'Nested Sub-Phase', parent: first_phase)
      second_sub_phase = create(:phase, name: 'Second Nested Sub-Phase', parent: first_phase)
      second_phase = create(:phase, name: 'Alpha Second Phase')
      author = create(:user, email: 'phase-index@example.com').authors.first

      parent_resource = create(:resource, name: 'Published Parent Resource', status: :published, author: author)
      sub_resource = create(:resource, name: 'Published Sub-Phase Resource', status: :published, author: author)
      second_sub_resource = create(:resource, name: 'Second Published Sub-Phase Resource', status: :published, author: author)
      draft_resource = create(:resource, name: 'Hidden Draft Resource', status: :draft, author: author)
      create(:phase_resource, phase: first_phase, resource: parent_resource)
      create(:phase_resource, phase: first_phase, resource: draft_resource)
      create(:phase_resource, phase: sub_phase, resource: sub_resource)
      create(:phase_resource, phase: second_sub_phase, resource: second_sub_resource)

      get phases_path

      expect(response).to have_http_status(:ok)
      phase_list = Nokogiri::HTML(response.body).at_css('#phase_sections_list').text
      expect(phase_list.index(first_phase.name)).to be < phase_list.index(second_phase.name)
      expect(phase_list.index(first_phase.name)).to be < phase_list.index(parent_resource.name)
      expect(phase_list.index(parent_resource.name)).to be < phase_list.index(sub_phase.name)
      expect(phase_list.index(sub_phase.name)).to be < phase_list.index(sub_resource.name)
      expect(phase_list.index(sub_resource.name)).to be < phase_list.index(second_phase.name)
      expect(phase_list.index(sub_resource.name)).to be < phase_list.index(second_sub_phase.name)
      expect(phase_list.index(second_sub_phase.name)).to be < phase_list.index(second_sub_resource.name)
      expect(phase_list).not_to include(draft_resource.name)
      expect(response.body).to include(resource_path(parent_resource), resource_path(sub_resource), resource_path(second_sub_resource))

      document = Nokogiri::HTML(response.body)
      expect(document.at_css('#phase_sections_list')['data-controller']).to include('phase-sticky')
      expect(document.css('[data-phase-sticky-root="true"] [data-phase-sticky-target="rootHeader"]').count).to eq(Phase.main_phases.count)
      expect(document.css('[data-phase-sticky-subphase="true"] [data-phase-sticky-target="subphaseHeader"]').count).to eq(Phase.sub_phases.count)
      expect(document.at_css('[aria-label="Filter phases"] button[aria-label="Expand all"]')).to be_nil
      expect(document.css("button[data-phase-disclosure-target='button'][aria-expanded='true']").count).to eq(0)
      expect(document.css("[data-phase-disclosure-target='content'][hidden]").count).to eq(Phase.main_phases.count)
      expect(document.css("button[data-phase-disclosure-target='resourceButton']")).to be_empty
      expect(document.at_css("ul#phase-resources-#{sub_phase.id}:not([hidden]) li a")&.text).to include(sub_resource.name)
      expect(document.css("[data-phase-sticky-subphase='true'] button[data-phase-disclosure-target='button']")).to be_empty
      expect(document.at_css("[data-phase-disclosure-name-value='#{sub_phase.name}'] h3")&.text).to eq(sub_phase.name)
      expect(document.at_css("h2 a[href='#{phase_path(first_phase)}']")&.text).to eq(first_phase.name)
    end

    it 'filters by audience while showing only published resources' do
      second_visible_phase = create(:phase, name: 'Another Visible Phase')
      visible_phase = create(:phase, name: 'Visible Phase')
      hidden_phase = create(:phase, name: 'Hidden Phase')
      author = create(:user, email: 'public-phase-filter@example.com').authors.first
      matching_audience = create(:audience_type, name: 'Matching Audience')
      other_audience = create(:audience_type, name: 'Other Audience')
      second_published_resource = create(:resource, name: 'Another Published Match', status: :published, author: author)
      published_resource = create(:resource, name: 'Published Match', status: :published, author: author)
      draft_resource = create(:resource, name: 'Draft Match', status: :draft, author: author)
      other_audience_resource = create(:resource, name: 'Other Audience Match', status: :published, author: author)

      [
        [ second_visible_phase, second_published_resource ],
        [ visible_phase, published_resource ],
        [ visible_phase, draft_resource ],
        [ hidden_phase, other_audience_resource ]
      ].each do |phase, resource|
        create(:phase_resource, phase: phase, resource: resource)
      end
      [ second_published_resource, published_resource, draft_resource ].each do |resource|
        create(:resource_audience_type, resource: resource, audience_type: matching_audience)
      end
      create(:resource_audience_type, resource: other_audience_resource, audience_type: other_audience)

      get phases_path, params: { audience_type_id: matching_audience.id }

      expect(response).to have_http_status(:ok)
      phase_list = Nokogiri::HTML(response.body).at_css('#phase_sections_list').text
      expect(phase_list.index(second_visible_phase.name)).to be < phase_list.index(visible_phase.name)
      expect(phase_list).to include(visible_phase.name, published_resource.name, second_published_resource.name)
      expect(phase_list).not_to include(hidden_phase.name, draft_resource.name, other_audience_resource.name)
      expect(response.body).to include('2 resources found')
      document = Nokogiri::HTML(response.body)
      expect(document.at_css('select[name="phase_id"]')).to be_present
      expect(document.at_css('select[name="audience_type_id"]')).to be_present
      expect(document.at_css('select[name="sort"]')).to be_nil
      expect(document.at_css('select[name="resource_status"]')).to be_nil

      get phases_path, params: { phase_id: visible_phase.id }

      phase_list = Nokogiri::HTML(response.body).at_css('#phase_sections_list').text
      expect(phase_list).to include(visible_phase.name, published_resource.name)
      expect(phase_list).not_to include(second_visible_phase.name, hidden_phase.name, draft_resource.name)
      expect(response.body).to include('1 resource found')
    end
  end

  let!(:parent_phase) { create(:phase, name: 'Foundation Phase', description: 'Main learning stage') }
  let!(:sub_phase) { create(:phase, name: 'Sub Phase One', parent: parent_phase, description: 'A child phase') }
  let!(:author) { create(:user, email: 'ada@example.com').authors.first }
  let!(:parent_resource) { create(:resource, name: 'Parent Resource', author: author) }
  let!(:sub_resource) { create(:resource, name: 'Child Resource', author: author) }

  before do
    create(:phase_resource, phase: parent_phase, resource: parent_resource)
    create(:phase_resource, phase: sub_phase, resource: sub_resource)
  end

  it 'shows the parent phase, its sub phases, and each phase resource list' do
    audience_type = create(:audience_type, name: 'Community members')
    sub_resource.audience_types << audience_type

    get phase_path(parent_phase)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(parent_phase.name)
    expect(response.body).to include(sub_phase.name)
    expect(response.body).to include(parent_resource.name)
    expect(response.body).to include(sub_resource.name)
    expect(response.body).to include(audience_type.name)
    expect(response.body).to include('Resources')
  end
end
