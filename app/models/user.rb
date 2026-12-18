class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :authors, dependent: :destroy
  has_many :user_requests, class_name: "UserRequest", foreign_key: :created_user_id, dependent: :destroy
  has_many :sent_org_invitations, class_name: "OrgInvitation", foreign_key: :invited_by_id, dependent: :destroy
  has_many :org_users, dependent: :destroy
  has_many :organizations, through: :org_users
  has_many :published_resources, class_name: "Resource", foreign_key: :published_by_id, inverse_of: :publisher

  normalizes :email, with: ->(e) { e.strip.downcase }

  # Returns true if this user has at least one submitted user request that was approved.
  def approved_user_request?
    user_requests.where(submitted: true, approved: true).exists?
  end

  after_create :create_default_author

  private

    def create_default_author
      return if authors.exists?

      authors.create(pen_name: "Default Author")
    end
end
