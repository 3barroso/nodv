module ApplicationHelper
  def phase_detail_path(phase, organization: nil)
    return phase_path(phase) unless organization

    phase_detail_organization_path(organization.slug, phase_id: phase.id)
  end
end
