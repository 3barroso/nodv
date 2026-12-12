class PhasesController < ApplicationController
  allow_unauthenticated_access only: %i[ index show ]

  def index
    @phase_options = Phase.public_phases.main_phases.order(:name).map { |phase| [ phase.name, phase.id ] }
    @audience_types = AudienceType.order(:name)
    @phase_id = Phase.public_phases.main_phases.where(id: params[:phase_id]).pick(:id)&.to_s
    @audience_type_id = AudienceType.where(id: params[:audience_type_id]).pick(:id)&.to_s
    phases = Phase.public_phases.main_phases
    phases = phases.where(id: @phase_id) if @phase_id.present?
    @phases = phases.to_a

    root_phase_ids = @phases.map(&:id)
    loaded_sub_phases_by_parent_id = if root_phase_ids.any?
      Phase.public_phases.where(parent_id: root_phase_ids).order(:position).to_a.group_by(&:parent_id)
    else
      {}
    end

    phase_ids = @phases.flat_map do |phase|
      [ phase.id, *loaded_sub_phases_by_parent_id.fetch(phase.id, []).map(&:id) ]
    end
    @phase_resources_by_phase_id = if phase_ids.any?
      phase_resources = PhaseResource.includes(resource: :audience_types)
      phase_resources = if @audience_type_id.present?
        phase_resources.joins(resource: :audience_types).where(audience_types: { id: @audience_type_id })
      else
        phase_resources.joins(:resource)
      end
      phase_resources.where(phase_id: phase_ids, resources: { status: Resource.statuses[:published] })
        .order("resources.name").group_by(&:phase_id)

    else
      {}
    end

    if @audience_type_id.present?
      matching_phases = Phase.where(id: @phase_resources_by_phase_id.keys).pluck(:id, :parent_id)
      matching_root_ids = matching_phases.map { |phase_id, parent_id| parent_id || phase_id }.uniq
      @phases.select! { |phase| matching_root_ids.include?(phase.id) }
    end

    @sub_phases_by_parent_id = @phases.each_with_object({}) do |phase, result|
      ordered_sub_phases = loaded_sub_phases_by_parent_id.fetch(phase.id, [])
      filter_sub_phases_by_audience_type!(ordered_sub_phases) if @audience_type_id.present?
      result[phase.id] = ordered_sub_phases
    end
    @resource_count = @phase_resources_by_phase_id.values.flatten.map(&:resource_id).uniq.size
  end

  def show
    @phase = Phase.includes(resources: :audience_types).find(params[:id])

    @sub_phases = @phase.sub_phases.order(:position).to_a
    @resource_sort = %w[ name_asc name_desc updated_at_desc updated_at_asc ].include?(params[:resource_sort]) ? params[:resource_sort] : "name_asc"
    @sub_phase_resources_by_id = load_sub_phase_resources
    if @resource_sort.start_with?("updated_at")
      direction = @resource_sort.end_with?("_asc") ? :asc : :desc
      @phase_resources = @phase.resources.includes(:audience_types).order(updated_at: direction, id: direction)
    else
      @phase_resources = @phase.resources.includes(:audience_types).order(name: @resource_sort == "name_desc" ? :desc : :asc)
    end
  end

  private

  def load_sub_phase_resources
    return {} if @sub_phases.empty?

    order = if @resource_sort.start_with?("updated_at")
      direction = @resource_sort.end_with?("_asc") ? "ASC" : "DESC"
      "resources.updated_at #{direction}, resources.id #{direction}"
    else
      direction = @resource_sort == "name_desc" ? "DESC" : "ASC"
      "resources.name #{direction}, resources.id ASC"
    end

    PhaseResource.includes(resource: :audience_types)
      .joins(:resource)
      .where(phase_id: @sub_phases.map(&:id))
      .order(order)
      .group_by(&:phase_id)
      .transform_values { |phase_resources| phase_resources.map(&:resource) }
  end

  # Filters sub_phases in-place to only those with resources matching the selected audience type.
  def filter_sub_phases_by_audience_type!(sub_phases)
    sub_phases.select! { |sub_phase| @phase_resources_by_phase_id.key?(sub_phase.id) }
  end
end
