require 'rails_helper'

RSpec.describe Phase, type: :model do
  it 'allows one level of sub-phases' do
    parent = create(:phase, name: 'Main')

    sub_phase = build(:phase, name: 'Sub', parent: parent)

    expect(sub_phase).to be_valid
  end

  it 'rejects deeper-than-one-level nesting' do
    parent = create(:phase, name: 'Main')
    sub_phase = create(:phase, name: 'Sub', parent: parent)

    nested_sub_phase = build(:phase, name: 'Nested', parent: sub_phase)

    expect(nested_sub_phase).not_to be_valid
    expect(nested_sub_phase.errors[:parent_id]).to include('phase is already a sub-phase; only one level of sub-phases allowed.')
  end

  it 'only allows admins to manage phases' do
    phase = create(:phase)

    expect(phase.manageable_by?(nil)).to be(false)
    expect(phase.manageable_by?(create(:user, email: 'phase-user@example.com'))).to be(false)
    expect(phase.manageable_by?(create(:user, email: 'phase-admin@example.com', admin: true))).to be(true)
  end
end
