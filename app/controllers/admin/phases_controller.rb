class Admin::PhasesController < Admin::BaseController
  before_action :require_admin

  def index
    load_phase_index
  end

  def new
    @phase = Phase.new(parent_id: params[:parent_id])
    @parent = Phase.find_by(id: params[:parent_id]) if params[:parent_id].present?
  end

  def create
    # ensure only admins can create (extra safety)
    unless current_user&.admin?
      redirect_to root_path, alert: "Access denied. Admins only." and return
    end

    @phase = Phase.new(phase_params)

    if @phase.save
      redirect_to edit_admin_phase_path(@phase), notice: "Phase created"
    else
      @parent = Phase.find_by(id: params.dig(:phase, :parent_id)) if params.dig(:phase, :parent_id).present?
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    # Eager-load parent and sub-phases to avoid N+1 queries in the edit view
    @phase = Phase.includes(:parent, :sub_phases).find(params[:id])
    @sub_phases = @phase.sub_phases.order(:position)
  end

  def update
    @phase = Phase.find(params[:id])
    unless current_user&.admin?
      redirect_to root_path, alert: "Access denied. Admins only." and return
    end

    if @phase.update(phase_params)
      redirect_to edit_admin_phase_path(@phase), notice: "Phase updated"
    else
      @sub_phases = @phase.sub_phases.order(:position)
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @phase = Phase.find(params[:id])
    @phase.destroy
    redirect_to admin_phases_path, notice: "Phase deleted"
  end

  def move_up
    @phase = Phase.find(params[:id])
    @phase.move_higher

    respond_to do |format|
      format.html { redirect_to admin_phases_path }
      format.json { render json: { success: true } }
      format.turbo_stream do
        load_phase_index
        render turbo_stream: turbo_stream.replace("admin_phases_list", partial: "admin/phases/list", locals: phase_list_locals)
      end
    end
  end

  def move_down
    @phase = Phase.find(params[:id])
    @phase.move_lower

    respond_to do |format|
      format.html { redirect_to admin_phases_path }
      format.json { render json: { success: true } }
      format.turbo_stream do
        load_phase_index
        render turbo_stream: turbo_stream.replace("admin_phases_list", partial: "admin/phases/list", locals: phase_list_locals)
      end
    end
  end

  private

  def load_phase_index
    @phase_options = Phase.main_phases.order(:name).map { |phase| [ phase.name, phase.id ] }
    @audience_types = AudienceType.order(:name)
    @phase_id = Phase.main_phases.where(id: params[:phase_id]).pick(:id)&.to_s
    @audience_type_id = AudienceType.where(id: params[:audience_type_id]).pick(:id)&.to_s
    @resource_status = Resource.statuses.key?(params[:resource_status]) ? params[:resource_status] : nil
    @sort = %w[ position name_asc name_desc ].include?(params[:sort]) ? params[:sort] : "position"

    phases = Phase.main_phases.includes(resources: :audience_types, sub_phases: { resources: :audience_types })
    phases = phases.where(id: @phase_id) if @phase_id.present?

    if resource_filters?
      matching_phases = matching_phase_rows
      matching_root_ids = matching_phases.map { |phase_id, parent_id| parent_id || phase_id }.uniq
      phases = phases.where(id: matching_root_ids)
    end

    @phases = ordered_phases(phases.to_a)
    @phase_resources_by_phase_id = {}
    @sub_phases_by_parent_id = {}

    @phases.each do |phase|
      @phase_resources_by_phase_id[phase.id] = matching_resources(phase)
      sub_phases = ordered_phases(phase.sub_phases.to_a)
      sub_phases.each do |sub_phase|
        @phase_resources_by_phase_id[sub_phase.id] = matching_resources(sub_phase)
      end
      sub_phases.select! { |sub_phase| @phase_resources_by_phase_id[sub_phase.id].any? } if resource_filters?
      @sub_phases_by_parent_id[phase.id] = sub_phases
    end

    @resource_count = @phase_resources_by_phase_id.values.flatten.map(&:id).uniq.size
  end

  def resource_filters?
    @audience_type_id.present? || @resource_status.present?
  end

  def matching_phase_rows
    phases = if @audience_type_id.present?
      Phase.joins(resources: :audience_types).where(audience_types: { id: @audience_type_id })
    else
      Phase.joins(:resources)
    end
    phases = phases.where(resources: { status: Resource.statuses[@resource_status] }) if @resource_status.present?
    phases.distinct.pluck(:id, :parent_id)
  end

  def ordered_phases(phases)
    case @sort
    when "name_asc"
      phases.sort_by(&:name)
    when "name_desc"
      phases.sort_by(&:name).reverse
    else
      phases.sort_by(&:position)
    end
  end

  def matching_resources(phase)
    resources = phase.resources.to_a
    resources = resources.select { |resource| resource.status == @resource_status } if @resource_status.present?
    if @audience_type_id.present?
      resources = resources.select do |resource|
        resource.audience_types.any? { |audience_type| audience_type.id.to_s == @audience_type_id }
      end
    end
    resources.sort_by(&:name)
  end

  def phase_list_locals
    {
      phases: @phases,
      phase_resources_by_phase_id: @phase_resources_by_phase_id,
      sub_phases_by_parent_id: @sub_phases_by_parent_id
    }
  end

  def phase_params
    params.require(:phase).permit(:name, :description, :summary, :parent_id)
  end
end
