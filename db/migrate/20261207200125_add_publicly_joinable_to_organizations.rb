class AddPubliclyJoinableToOrganizations < ActiveRecord::Migration[8.1]
  def change
    add_column :organizations, :publicly_joinable, :boolean, default: false, null: false
  end
end
