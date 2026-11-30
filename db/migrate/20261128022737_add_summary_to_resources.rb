class AddSummaryToResources < ActiveRecord::Migration[8.1]
  def change
    add_column :resources, :summary, :text
  end
end
