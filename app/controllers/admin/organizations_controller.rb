class Admin::OrganizationsController < Admin::BaseController
  before_action :require_admin, only: [ :index, :new, :create, :destroy ]
  before_action :set_organization, except: [ :create, :new, :index ]
  before_action :ensure_org_access, only: [ :edit, :update, :preview ]
  before_action :require_admin, only: [ :new, :create, :destroy ]  

  def create
    @organization = Organization.new(org_params)

    if @organization.valid?
      Organization.transaction do
        @organization.save!
        OrganizationPhaseTemplate.call(@organization)
      end
      redirect_to organization_root_path(@organization.slug), notice: "Organization successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
  end

  def edit
  end

  def preview
    markdown = Commonmarker.to_html(params[:body].to_s, options: {
      parse: { smart: true },
      extension: { table: true, strikethrough: true }
    })
    content = ActionText::Content.new(markdown)
    @preview_html = helpers.render_action_text_content(content)
    render turbo_stream: turbo_stream.update("preview", @preview_html)
  end

  def index
    @organizations = Organizations.all
  end

  def show
  end

  def new
    @organization = Organization.new
  end

  def update
    if @organization&.update(org_params)
      redirect_to organization_root_path(@organization.slug), notice: "Organization successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

    def set_organization
      @organization = Organization.find_by(slug: params[:id]) || Organization.find_by(id: params[:id])
    end

    def org_params
      params.require(:organization).permit(:name, :description, :summary, :publicly_joinable, :slug)
    end

    def ensure_org_access
      unless @organization&.manageable_by?(current_user)
        redirect_to root_path, alert: "Access Denied."
      end
    end
end
