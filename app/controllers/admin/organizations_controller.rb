class Admin::OrganizationsController < Admin::BaseController
  before_action :require_admin, only: [ :index, :new, :create, :destroy ]
  before_action :set_organization, except: [ :create, :new, :index ]
  before_action :ensure_org_access, only: [ :edit, :update ]

  def create
  end

  def destroy
  end

  def edit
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
      redirect_to admin_author_path(@author), notice: "Organization successfully updated."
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
