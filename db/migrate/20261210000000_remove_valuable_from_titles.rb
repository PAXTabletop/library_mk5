class RemoveValuableFromTitles < ActiveRecord::Migration
  def change
    remove_column :titles, :valuable, :boolean, default: false
  end
end
