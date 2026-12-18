class Resource < ApplicationRecord
  belongs_to :author
  belongs_to :publisher, class_name: "User", foreign_key: :published_by_id, optional: true
  belongs_to :organization, optional: true

  has_many :phase_resources, dependent: :destroy
  has_many :phases, through: :phase_resources

  has_many :resource_audience_types, dependent: :destroy
  has_many :audience_types, through: :resource_audience_types

  has_rich_text :description
  has_one_attached :pdf

  enum :status, { draft: 0, published: 1, archived: 2 }, default: :draft

  validate :validate_publication, if: :changing_to_published?
  validate :validate_phase_organization

  def manageable_by?(user)
    return false if user.nil?

    user.admin? || author&.user_id == user.id ||
      organization&.org_users&.exists?(user: user, admin: true) || false
  end

  def markdown_content
    return if self.description.blank?

    body = self.description.body
    plain_text_html = ActionText::Content.new(body.to_plain_text).to_html
    return body.to_html unless body.to_html == plain_text_html

    Commonmarker.to_html(body.to_plain_text, options: {
      parse: { smart: true },
      extension: { table: true, strikethrough: true }
    })
  end

  private

    def changing_to_published?
      # should this just check if the status is published, and then validate whos doing the saving (?)
      # could lead to resource is changed to a draft (?) unless user is the original author or an admin / org_user.admin
      will_save_change_to_status? && status == "published"
    end

    def validate_publication
      errors.add(:name, "Resources require a name") if name.blank?

      publisher_is_admin = publisher&.admin?
      publisher_is_organization_admin = organization&.org_users&.exists?(user: publisher, admin: true)
      return if publisher_is_admin || publisher_is_organization_admin

      errors.add(:published_by_id, "must be an admin or an administrator of the owning organization")
    end

    def validate_phase_organization
      return unless phases.any? { |phase| phase.organization_id != organization_id }

      errors.add(:phases, "must belong to the resource's organization")
    end
end
