class UserRequestsController < ApplicationController
  allow_unauthenticated_access only: [ :new, :create ]

  def new
    @organization = Organization.find_by!(slug: params[:organization_slug] || params[:slug])
    @user_request = @organization.user_requests.new(email: current_user&.email)
  end

  def create
    @organization = Organization.find_by!(slug: params[:organization_slug] || params[:slug])
    @user_request = @organization.user_requests.new(user_request_params)
    @user_request.email = current_user.email if current_user
    @user_request.submitted = true
    @user_request.created_user = current_user

    if @user_request.save
      redirect_to organization_root_path(@organization.slug), notice: "Your request to join #{@organization.name} has been submitted."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def user_request_params
      params.require(:user_request).permit(:email, :first_name, :last_name, :purpose, :reason, :document)
    end
end
