class OrgInvitation < ApplicationRecord
  belongs_to :organization
  belongs_to :invited_by, class_name: "User"
  belongs_to :user_request, optional: true

  before_validation :generate_token, on: :create
  before_validation :set_expiration, on: :create

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :token, presence: true, uniqueness: true
  validates :expires_at, presence: true
  normalizes :email, with: ->(email) { email.strip.downcase }

  scope :pending, -> { where(accepted_at: nil, revoked_at: nil).where("expires_at > ?", Time.current) }

  def usable?
    accepted_at.nil? && revoked_at.nil? && expires_at.future?
  end

  def accept!(user)
    raise ActiveRecord::RecordInvalid, self unless usable?
    raise ActiveRecord::RecordInvalid, self unless user.email.casecmp?(email)

    transaction do
      organization.org_users.find_or_create_by!(user: user)
      user_request&.update!(created_user: user) if user_request&.approved?
      update!(accepted_at: Time.current)
    end
  end

  private

  def generate_token
    self.token ||= SecureRandom.urlsafe_base64(32)
  end

  def set_expiration
    self.expires_at ||= 7.days.from_now
  end
end
