class Organization < ApplicationRecord
  has_many :org_users, dependent: :destroy
  has_many :users, through: :org_users
  has_many :org_phases, dependent: :destroy
  has_many :phases, through: :org_phases
  has_many :org_resources, dependent: :destroy
  has_many :resources, through: :org_resources

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true
end