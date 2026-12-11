# frozen_string_literal: true

class CreateTimebankEntries < ActiveRecord::Migration[8.0]
  def change
    create_table :timebank_entries do |t|
      t.references :user, foreign_key: true
      t.string :shift_code, null: false
      t.string :shift_title, null: false
      t.string :pickup_address
      t.integer :households_count, null: false, default: 4
      t.decimal :distance_miles, precision: 5, scale: 2, null: false, default: 4.6
      t.string :transport_mode, null: false, default: "walking_bicycle_vehicle"
      t.decimal :hours_contributed, precision: 5, scale: 2, null: false, default: 2.0
      t.string :node_code, null: false, default: "#OAK-01"
      t.string :state, null: false, default: "open"

      t.timestamps
    end

    add_index :timebank_entries, :shift_code, unique: true
  end
end
