class Admin::ResourcesController < Admin::BaseController
  before_action :set_resource, only: [ :edit, :update, :destroy ]
  before_action :ensure_resource_access, only: [ :edit, :update, :destroy ]
  before_action :set_audience_types, only: [ :edit, :update ]
  before_action :set_phases, only: [ :edit, :update ]

  def create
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
    @resources = Resource.all.includes(:phases, :audience_types)
  end

  def new
  end

  def preview
    content = ActionText::Content.new(params[:body].to_s)
    @preview_html = helpers.render_action_text_content(content)
    render turbo_stream: turbo_stream.update("preview", @preview_html)
  end

  private
    def set_resource
      @resource = Resource.find(params[:id])
    end

    def set_audience_types
      @audience_types = AudienceType.order(:name)
    end

    def set_phases
      @phases = Phase.main_phases.includes(:sub_phases)
      @associated_phases = @resource.phases.includes(:parent).order(:position, :name)
    end

    def ensure_resource_access
      unless @resource.manageable_by?(current_user)
        redirect_to root_path, alert: "Access Denied."
      end
    end

    def resource_params
      params.require(:resource).permit(:name, :summary, :description, :status, :author_id, audience_type_ids: [], phase_ids: [])
    end
end
