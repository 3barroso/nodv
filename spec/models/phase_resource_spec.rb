require 'rails_helper'

RSpec.describe PhaseResource, type: :model do
  it 'belongs to a phase and resource' do
    phase = create(:phase)
    owner = create(:user, email: 'phase-resource-owner@example.com')
    resource = create(:resource, author: owner.authors.first)

    phase_resource = create(:phase_resource, phase: phase, resource: resource)

    expect(phase_resource.phase).to eq(phase)
    expect(phase_resource.resource).to eq(resource)
  end

  it 'requires a phase and resource' do
    phase_resource = described_class.new

    expect(phase_resource).not_to be_valid
    expect(phase_resource.errors[:phase]).to be_present
    expect(phase_resource.errors[:resource]).to be_present
  end
end
