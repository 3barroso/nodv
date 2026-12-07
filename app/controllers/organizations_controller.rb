class OrganizationsController < ApplicationController
  allow_unauthenticated_access only: %i[ index show ]
  before_action :set_organization, only: %i[ show ]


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
    @phases = @organization.phases.includes(:parent).order(:position, :name)
    @resources = @organization.resources.published
      .includes(:audience_types, phases: :parent)
      .order(:name)
  end

  private

    def set_organization
      @organization = Organization.find_by(slug: params[:slug]) || Organization.find_by(id: params[:slug])
    end
end
