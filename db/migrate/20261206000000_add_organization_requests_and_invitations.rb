class AddOrganizationRequestsAndInvitations < ActiveRecord::Migration[8.1]
  def change
    add_reference :user_requests, :organization, foreign_key: true

    if index_exists?(:user_requests, name: "index_user_requests_on_pending_submitted_email")
      remove_index :user_requests, name: "index_user_requests_on_pending_submitted_email"
    end

    add_index :user_requests, [ :organization_id, :email ],
      unique: true,
      where: "reviewed = false AND submitted = true AND organization_id IS NOT NULL",
      name: "index_user_requests_on_org_pending_email"

    create_table :org_invitations do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :invited_by, null: false, foreign_key: { to_table: :users }
      t.references :user_request, foreign_key: true
      t.string :email, null: false
      t.string :token, null: false
      t.datetime :expires_at, null: false
      t.datetime :accepted_at
      t.datetime :revoked_at

      t.timestamps
    end

    add_index :org_invitations, :token, unique: true
    add_index :org_invitations, [ :organization_id, :email ]
  end
end
