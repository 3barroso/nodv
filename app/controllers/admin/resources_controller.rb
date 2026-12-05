class Admin::ResourcesController < Admin::BaseController
  before_action :require_admin, only: [ :create, :new ]
  before_action :set_resource, only: [ :edit, :update, :destroy ]
  before_action :ensure_resource_access, only: [ :edit, :update, :destroy ]
  before_action :set_audience_types, only: [ :create, :edit, :new, :update ]
  before_action :set_phases, only: [ :create, :edit, :new, :update ]
  before_action :set_authors, only: [ :create, :edit, :new, :update ]

  def create
    @resource = Resource.new(resource_params)

    if @resource.save
      redirect_to admin_resources_path, notice: "Resource created."
    else
      @associated_phases = @resource.phases.includes(:parent).order(:position, :name)
      flash.now[:alert] = @resource.errors.full_messages.to_sentence
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
  end

  def edit
  end

  def update
    if @resource.update(resource_params)
      redirect_to admin_resources_path, notice: "Resource updated."
    else
      flash.now[:alert] = @resource.errors.full_messages.to_sentence
      render :edit, status: :unprocessable_entity
    end
  end

  def index
    @phase_options = Phase.main_phases.order(:name).map { |phase| [ phase.name, phase.id ] }
    @audience_types = AudienceType.order(:name)
    @sort = %w[ created_at_desc created_at_asc updated_at_desc updated_at_asc ].include?(params[:sort]) ? params[:sort] : "created_at_desc"
    @phase_id = Phase.where(id: params[:phase_id]).pick(:id)&.to_s
    @audience_type_id = AudienceType.where(id: params[:audience_type_id]).pick(:id)&.to_s
    @status = Resource.statuses.key?(params[:status]) ? params[:status] : nil

    @resources = visible_resources.includes({ phases: :parent }, :audience_types, :author)
    @resources = @resources.where(status: Resource.statuses[@status]) if @status.present?
    if @phase_id.present?
      phase = Phase.includes(:sub_phases).find(@phase_id)
      phase_ids = phase.parent_id.nil? ? [ phase.id, *phase.sub_phases.ids ] : [ phase.id ]
      @resources = @resources.where(id: Resource.joins(:phases).where(phases: { id: phase_ids }).select(:id))
    end
    if @audience_type_id.present?
      @resources = @resources.where(id: Resource.joins(:audience_types).where(audience_types: { id: @audience_type_id }).select(:id))
    end

    column = @sort.start_with?("updated_at") ? :updated_at : :created_at
    direction = @sort.end_with?("_asc") ? :asc : :desc
    @resources = @resources.order(column => direction, id: direction)
  end

  def new
    @resource = Resource.new(author: current_user.authors.find_by(primary: true) || current_user.authors.first)
  end

  def preview
    content = ActionText::Content.new(params[:body].to_s)
    @preview_html = helpers.render_action_text_content(content)
    render turbo_stream: turbo_stream.update("preview", @preview_html)
  end

  private

    def visible_resources
      return Resource.all if current_user&.admin?

      if current_user
        Resource.joins(:author).where(authors: { user_id: current_user.id })
      end
    end

    def set_resource
      @resource = Resource.find(params[:id])
    end

    def set_audience_types
      @audience_types = AudienceType.order(:name)
    end

    def set_phases
      @phases = Phase.main_phases.includes(:sub_phases)
      @associated_phases = if @resource&.persisted?
        @resource.phases.includes(:parent).order(:position, :name)
      else
        Phase.none
      end
    end

    def set_authors
      @authors = current_user.authors.includes(:user).order(:pen_name, :id)
    end

    def ensure_resource_access
      unless @resource.manageable_by?(current_user)
        redirect_to root_path, alert: "Access Denied."
      end
    end

    def resource_params
      params.require(:resource).permit(:name, :summary, :description, :pdf, :status, :author_id, audience_type_ids: [], phase_ids: [])
    end
end
