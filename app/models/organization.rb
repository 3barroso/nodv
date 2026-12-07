class Organization < ApplicationRecord
  has_many :org_users, dependent: :destroy
  has_many :users, through: :org_users
  has_many :org_phases, dependent: :destroy
  has_many :phases, through: :org_phases
  has_many :org_resources, dependent: :destroy
  has_many :resources, through: :org_resources
  has_many :user_requests, dependent: :destroy
  has_many :org_invitations, dependent: :destroy

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true

  def manageable_by?(user)
    user&.admin? || org_users.exists?(user: user, admin: true)
  end
end
