class ResourcesController < ApplicationController
  allow_unauthenticated_access only: %i[ index show pdf ]
  before_action :set_resource, only: %i[ show pdf ]
  before_action :check_resources_status, only: %i[ show pdf ]


  def index
    @phase_options = Phase.main_phases.map { |phase| [ phase.name, phase.id ] }
    @audience_types = AudienceType.order(:name)
    @sort = %w[ created_at_desc created_at_asc updated_at_desc updated_at_asc ].include?(params[:sort]) ? params[:sort] : "created_at_desc"
    @phase_id = Phase.where(id: params[:phase_id]).pick(:id)&.to_s
    @audience_type_id = AudienceType.where(id: params[:audience_type_id]).pick(:id)&.to_s

    @resources = Resource.published.includes(:audience_types, phases: :parent)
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

  def show
    @markdown = @resource.markdown_content
  end

  def pdf
    raise ActiveRecord::RecordNotFound unless @resource.pdf.attached?

    send_data @resource.pdf.download,
      filename: @resource.pdf.filename.to_s,
      type: "application/pdf",
      disposition: "inline"
  end

  private

    def set_resource
      @resource = Resource.includes(author: :user, phases: :phase_resources).find(params[:id])
    end

    def check_resources_status
      unless @resource.status == "published" || current_user&.admin? || @resource.author&.user_id == current_user&.id
        redirect_to resources_path, alert: "Resource not found."
      end
    end
end
