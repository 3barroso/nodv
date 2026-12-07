class Organization < ApplicationRecord
  has_rich_text :description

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

  def markdown_content
    return if description.blank?

    body = description.body
    markdown_source = body.to_plain_text
    return render_markdown(markdown_source) if markdown_source.match?(/(?:\*\*|__|~~|`|^\s{0,3}\#{1,6}\s|^\s*[-*+]\s|^\s*\d+\.\s|\[[^\]]+\]\([^)]+\))/m)
    return body.to_html unless body.to_html == markdown_source

    render_markdown(markdown_source)
  end

  private

  def render_markdown(markdown)
    Commonmarker.to_html(markdown, options: {
      parse: { smart: true },
      extension: { table: true, strikethrough: true }
    })
  end
end
