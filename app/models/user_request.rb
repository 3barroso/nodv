# app/models/user_request.rb
class UserRequest < ApplicationRecord
  has_one_attached :document

  belongs_to :organization
  belongs_to :reviewed_by, class_name: "User", optional: true
  belongs_to :created_user, class_name: "User", optional: true
  has_many :org_invitations, dependent: :nullify

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :first_name, :last_name, :purpose, :reason, presence: true

  validate :no_pending_requests, on: :create

  scope :pending,  -> { where(reviewed: false, submitted: true) }
  scope :reviewed, -> { where(reviewed: true) }
  scope :approved, -> { where(reviewed: true, approved: true) }
  scope :rejected, -> { where(reviewed: true, approved: false, submitted: true) }

  # Convenience status helpers
  def draft?
    !submitted && !reviewed
  end

  def submitted?
    submitted
  end

  def pending?
    submitted && !reviewed
  end

  def reviewed?
    reviewed
  end

  def approved?
    reviewed && approved
  end

  def rejected?
    reviewed && !approved
  end

  private

  def no_pending_requests
    if organization && UserRequest.pending.exists?(organization_id: organization.id, email: email)
      errors.add(:email, "already has a pending request for this organization")
    end
  end
end
