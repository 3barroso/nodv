class OrganizationsController < ApplicationController
  allow_unauthenticated_access only: %i[ index show phases resources ]
  before_action :set_organization, only: %i[ show members phases resources ]


  def index
    @name = params[:name].to_s.strip
    @organizations = Organization.order(:name)
    if @name.present?
      @organizations = @organizations.where(
        "name ILIKE ?",
        "%#{Organization.sanitize_sql_like(@name)}%"
      )
    end
  end

  def show
    @phases = Phase.for_organization(@organization).includes(:parent).order(:position, :name)
    @resources = @organization.resources.published
      .includes(:audience_types, phases: :parent)
      .order(:name)
  end

  def members
    authorize_organization_management!
    @members = @organization.users.includes(:org_users).order(:email)
  end

  def phases
    organization_phases = Phase.for_organization(@organization)
    @phase_options = organization_phases.main_phases.order(:name).map { |phase| [ phase.name, phase.id ] }
    @audience_types = AudienceType.order(:name)
    @phase_id = organization_phases.main_phases.where(id: params[:phase_id]).pick(:id)&.to_s
    @audience_type_id = AudienceType.where(id: params[:audience_type_id]).pick(:id)&.to_s

    phases = organization_phases.main_phases
    phases = phases.where(id: @phase_id) if @phase_id.present?
    @phases = phases.includes(:parent).to_a

    root_phase_ids = @phases.map(&:id)
    loaded_sub_phases_by_parent_id = if root_phase_ids.any?
      organization_phases.where(parent_id: root_phase_ids).order(:position).to_a.group_by(&:parent_id)
    else
      {}
    end

    phase_ids = @phases.flat_map do |phase|
      [ phase.id, *loaded_sub_phases_by_parent_id.fetch(phase.id, []).map(&:id) ]
    end
    @phase_resources_by_phase_id = if phase_ids.any?
      phase_resources = PhaseResource.includes(resource: :audience_types).joins(:resource)
      if @audience_type_id.present?
        phase_resources = phase_resources.joins(resource: :audience_types).where(audience_types: { id: @audience_type_id })
      end
      phase_resources.where(phase_id: phase_ids, resources: { status: Resource.statuses[:published] })
        .order("resources.name").group_by(&:phase_id)
    else
      {}
    end

    if @audience_type_id.present?
      matching_phases = organization_phases.where(id: @phase_resources_by_phase_id.keys).pluck(:id, :parent_id)
      matching_root_ids = matching_phases.map { |phase_id, parent_id| parent_id || phase_id }.uniq
      @phases.select! { |phase| matching_root_ids.include?(phase.id) }
    end

    @sub_phases_by_parent_id = @phases.each_with_object({}) do |phase, result|
      sub_phases = loaded_sub_phases_by_parent_id.fetch(phase.id, [])
      sub_phases.select! { |sub_phase| @phase_resources_by_phase_id.key?(sub_phase.id) } if @audience_type_id.present?
      result[phase.id] = sub_phases
    end
    @resource_count = @phase_resources_by_phase_id.values.flatten.map(&:resource_id).uniq.size
  end

  def resources
    organization_phases = Phase.for_organization(@organization)
    @phase_options = organization_phases.main_phases.order(:name).map { |phase| [ phase.name, phase.id ] }
    @audience_types = AudienceType.order(:name)
    @sort = %w[ created_at_desc created_at_asc updated_at_desc updated_at_asc ].include?(params[:sort]) ? params[:sort] : "created_at_desc"
    @phase_id = organization_phases.main_phases.where(id: params[:phase_id]).pick(:id)&.to_s
    @audience_type_id = AudienceType.where(id: params[:audience_type_id]).pick(:id)&.to_s

    @resources = @organization.resources.published
      .includes(:audience_types, phases: :parent)
    if @phase_id.present?
      phase_ids = [ @phase_id, *organization_phases.where(parent_id: @phase_id).pluck(:id) ]
      @resources = @resources.where(id: Resource.joins(:phases).where(phases: { id: phase_ids }).select(:id))
    end
    if @audience_type_id.present?
      @resources = @resources.where(id: Resource.joins(:audience_types)
        .where(audience_types: { id: @audience_type_id }).select(:id))
    end

    column = @sort.start_with?("updated_at") ? :updated_at : :created_at
    direction = @sort.end_with?("_asc") ? :asc : :desc
    @resources = @resources.order(column => direction, id: direction)
  end

  private

    def authorize_organization_management!
      return if @organization.manageable_by?(current_user)

      redirect_to organization_root_path(@organization.slug), alert: "Access denied."
    end

    def set_organization
      @organization = Organization.find_by(slug: params[:slug]) || Organization.find_by(id: params[:slug])
    end
end
