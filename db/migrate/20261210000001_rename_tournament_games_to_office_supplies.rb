class RenameTournamentGamesToOfficeSupplies < ActiveRecord::Migration
  def change
    rename_table :tournament_games, :office_supplies
    rename_column :office_supplies, :title, :item
    remove_column :office_supplies, :expansion, :boolean, default: false
  end
end
