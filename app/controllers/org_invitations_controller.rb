class OrgInvitationsController < ApplicationController
  allow_unauthenticated_access only: [ :show, :accept ]
  before_action :set_invitation, only: [ :show, :accept, :destroy ]
  before_action :set_organization, only: [ :index, :create, :destroy ]
  before_action :authorize_organization, only: [ :index, :create, :destroy ]

  def index
    @invitations = @organization.org_invitations.order(created_at: :desc)
  end

  def create
    invitation = @organization.org_invitations.create!(
      email: params.require(:org_invitation).fetch(:email),
      invited_by: current_user
    )
    redirect_to organization_invitations_path(@organization.slug),
      notice: "Invitation link: #{org_invitation_url(invitation.token)}"
  rescue ActiveRecord::RecordInvalid => error
    redirect_to organization_invitations_path(@organization.slug), alert: error.record.errors.full_messages.to_sentence
  end

  def destroy
    @invitation.update!(revoked_at: Time.current)
    redirect_to organization_invitations_path(@organization.slug), notice: "Invitation revoked."
  end

  def show
    raise ActiveRecord::RecordNotFound unless @invitation.usable?
    raise ActiveRecord::RecordNotFound if current_user && !current_user.email.casecmp?(@invitation.email)
    session[:return_to_after_authenticating] = org_invitation_path(@invitation.token) if !current_user && User.exists?(email: @invitation.email)
    @existing_user = User.exists?(email: @invitation.email)
  end

  def accept
    raise ActiveRecord::RecordNotFound unless @invitation.usable?

    user = current_user
    if user
      raise ActiveRecord::RecordNotFound unless user.email.casecmp?(@invitation.email)
    else
      user = User.new(
        email: @invitation.email,
        password: params[:password],
        password_confirmation: params[:password_confirmation]
      )
      if params[:password].to_s.length < 8
        user.errors.add(:password, "must be at least 8 characters")
        @user = user
        render :show, status: :unprocessable_content
        return
      end
      unless user.save
        @user = user
        render :show, status: :unprocessable_content
        return
      end
    end

    @invitation.accept!(user)
    start_new_session_for(user) unless current_user
    redirect_to organization_root_path(@invitation.organization.slug), notice: "You joined #{@invitation.organization.name}."
  end

  private

  def set_organization
    @organization = @invitation&.organization || Organization.find_by(slug: params[:organization_slug])|| Organization.find_by(slug: params[:organization_slug]) || Organization.find_by(id: params[:organization_slug])
  end

  def authorize_organization
    return if @organization.manageable_by?(current_user)

    redirect_to organization_root_path(@organization.slug), alert: "Access denied."
  end

  def set_invitation
    if params[:id].present?
      @invitation = OrgInvitation.find(params[:id])
    else
      @invitation = OrgInvitation.find_by!(token: params[:token])
    end
  end
end
