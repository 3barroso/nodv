class OrganizationUserRequestsController < ApplicationController
  before_action :set_user_request, only: [ :show, :update ]
  before_action :set_organization
  before_action :authorize_organization

  def index
    @user_requests = @organization.user_requests.order(created_at: :desc)
  end

  def show
  end

  def update
    if @user_request.update(review_params.merge(reviewed: true, reviewed_by: current_user))
      if @user_request.approved?
        invitation = @user_request.org_invitations.pending.first || @organization.org_invitations.create!(
          email: @user_request.email,
          invited_by: current_user,
          user_request: @user_request
        )
        redirect_to user_request_path(@user_request),
          notice: "Request approved. Invitation link: #{org_invitation_url(invitation.token)}"
      else
        redirect_to user_request_path(@user_request), notice: "Request reviewed."
      end
    else
      render :show, status: :unprocessable_entity
    end
  end

  private

  def set_organization
    @organization = @user_request&.organization || Organization.find_by(slug: params[:organization_slug]) || Organization.find_by(id: params[:organization_slug])
  end

  def authorize_organization
    return if @organization.manageable_by?(current_user)

    redirect_to organization_root_path(@organization.slug), alert: "Access denied."
  end

  def set_user_request
    @user_request = UserRequest.find(params[:id])
  end

  def review_params
    params.require(:user_request).permit(:approved, :rejection_reason)
  end
end
