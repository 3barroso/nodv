class CreateOrganizations < ActiveRecord::Migration[8.1]
  def change
    create_table :organizations do |t|
      t.string :slug, null: false
      t.string :name, null: false
      t.text :description
      t.text :summary

      t.timestamps
    end

    add_index :organizations, :slug, unique: true

    add_reference :phases, :organization, foreign_key: true, index: true
    add_reference :resources, :organization, foreign_key: true, index: true
    add_reference :resources, :published_by, foreign_key: { to_table: :users }, index: true

    create_table :org_users do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.boolean :admin, default: false, null: false

      t.timestamps
    end
    add_index :org_users, [ :organization_id, :user_id ], unique: true
  end
end
