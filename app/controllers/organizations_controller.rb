class OrganizationsController < ApplicationController
  allow_unauthenticated_access only: %i[ index show phases ]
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
    @phases = Phase.for_organization(@organization).includes(:parent).order(:position, :name)
  end

  def resources
    @resources = @organization.resources.published
      .includes(:audience_types, phases: :parent)
      .order(:name)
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
