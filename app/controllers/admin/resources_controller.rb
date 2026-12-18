class Admin::ResourcesController < Admin::BaseController
  before_action :set_organization, if: -> { params[:organization_slug].present? || params[:slug].present? }
  before_action :authorize_organization_access, if: -> { @organization.present? }
  before_action :authorize_resource_creation, only: [ :create, :new ]
  before_action :set_resource, only: [ :edit, :update, :destroy ]
  before_action :ensure_resource_access, only: [ :edit, :update, :destroy ]
  before_action :set_audience_types, only: [ :create, :edit, :new, :update ]
  before_action :set_phases, only: [ :create, :edit, :new, :update ]
  before_action :set_authors, only: [ :create, :edit, :new, :update ]

  def create
    @resource_form_url = resource_form_url
    @resource_cancel_path = resources_index_path
    @resource = Resource.new(resource_params)
    @resource.organization = @organization
    @resource.author = current_user.authors.find_by(primary: true) || current_user.authors.first if @organization && !current_user.admin?
    @resource.publisher = current_user if @resource.published?

    if @resource.save
      redirect_to resources_index_path, notice: "Resource created."
    else
      @associated_phases = @resource.phases.includes(:parent).order(:position, :name)
      flash.now[:alert] = @resource.errors.full_messages.to_sentence
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
  end

  def edit
    @resource_form_url = resource_form_url(@resource)
    @resource_cancel_path = resources_index_path
  end

  def update
    @resource_form_url = resource_form_url(@resource)
    @resource_cancel_path = resources_index_path
    was_published = @resource.published?
    attributes = resource_params
    @resource.assign_attributes(attributes)
    @resource.publisher = current_user if @resource.published? && !was_published

    if @resource.save
      redirect_to resource_path(@resource), notice: "Resource updated."
    else
      flash.now[:alert] = @resource.errors.full_messages.to_sentence
      render :edit, status: :unprocessable_entity
    end
  end

  def index
    phase_scope = @organization ? @organization.phases : Phase.all
    @phase_options = phase_scope.main_phases.order(:name).map { |phase| [ phase.name, phase.id ] }
    @audience_types = AudienceType.order(:name)
    @organizations = Organization.order(:name) if current_user.admin? && @organization.nil?
    @organization_id = Organization.where(id: params[:organization_id]).pick(:id)&.to_s if current_user.admin? && @organization.nil?
    @sort = %w[ created_at_desc created_at_asc updated_at_desc updated_at_asc ].include?(params[:sort]) ? params[:sort] : "created_at_desc"
    @phase_id = phase_scope.where(id: params[:phase_id]).pick(:id)&.to_s
    @audience_type_id = AudienceType.where(id: params[:audience_type_id]).pick(:id)&.to_s
    @status = Resource.statuses.key?(params[:status]) ? params[:status] : nil

    @resources = visible_resources.includes({ phases: :parent }, :audience_types, :author, :organization, :publisher)
    @resources = @resources.where(organization_id: @organization_id) if @organization_id.present?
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
    @resources_index_path = resources_index_path
    @new_resource_path = @organization ? new_organization_admin_resource_path(@organization.slug) : new_admin_resource_path
  end

  def new
    @resource = Resource.new(author: current_user.authors.find_by(primary: true) || current_user.authors.first)
    @resource_form_url = resource_form_url
    @resource_cancel_path = resources_index_path
  end

  def preview
    content = ActionText::Content.new(params[:body].to_s)
    @preview_html = helpers.render_action_text_content(content)
    render turbo_stream: turbo_stream.update("preview", @preview_html)
  end

  private

    def visible_resources
      return @organization.resources if @organization
      return Resource.all if current_user&.admin?

      if current_user
        Resource.joins(:author).where(authors: { user_id: current_user.id })
      end
    end

    def set_resource
      @resource = @organization ? @organization.resources.find(params[:id]) : Resource.find(params[:id])
      @organization ||= @resource.organization
    end

    def set_audience_types
      @audience_types = AudienceType.order(:name)
    end

    def set_phases
      phase_scope = @organization ? @organization.phases : Phase.public_phases
      @phases = phase_scope.main_phases.includes(:sub_phases)
      @associated_phases = if @resource&.persisted?
        @resource.phases.includes(:parent).order(:position, :name)
      else
        Phase.none
      end
    end

    def set_authors
      authors = current_user.admin? ? Author.all : current_user.authors
      @authors = authors.includes(:user).order(:pen_name, :id)
    end

    def ensure_resource_access
      unless @resource.manageable_by?(current_user)
        redirect_to root_path, alert: "Access Denied."
      end
    end

    def set_organization
      organization_identifier = params[:organization_slug] || params[:slug]
      @organization = Organization.find_by(slug: organization_identifier) || Organization.find(organization_identifier)
    end

    def authorize_organization_access
      return if @organization.manageable_by?(current_user) || @organization.org_users.exists?(user: current_user)

      redirect_to organization_root_path(@organization.slug), alert: "Access denied."
    end

    def authorize_resource_creation
      return require_admin unless @organization
      return if @organization.manageable_by?(current_user) || @organization.org_users.exists?(user: current_user)

      redirect_to organization_root_path(@organization.slug), alert: "Access denied."
    end

    def resources_index_path
      @organization ? organization_admin_resources_path(@organization.slug) : admin_resources_path
    end

    def resource_form_url(resource = nil)
      return resource ? admin_resource_path(resource) : admin_resources_path unless @organization

      resource ? organization_admin_resource_path(@organization.slug, resource) : organization_admin_resources_path(@organization.slug)
    end

    def resource_params
      attributes = params.require(:resource).permit(:name, :summary, :description, :pdf, :status, :author_id, audience_type_ids: [], phase_ids: [])
      if params.dig(:resource)&.key?(:phase_ids)
        selected_phase_ids = Array(attributes[:phase_ids]).reject(&:blank?)
        phase_scope = @organization ? @organization.phases : Phase.public_phases
        attributes[:phase_ids] = phase_scope.where(id: selected_phase_ids).ids.map(&:to_s)
      end

      if @organization
        attributes.delete(:author_id) unless current_user.admin?
      end
      attributes
    end
end
