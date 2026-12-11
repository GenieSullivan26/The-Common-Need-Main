# frozen_string_literal: true

class CreateHubs < ActiveRecord::Migration[8.0]
  def change
    create_table :hubs do |t|
      t.references :partner_organization, foreign_key: true
      t.string :slug, null: false
      t.string :title, null: false
      t.string :short_name, null: false
      t.string :subtitle
      t.string :categories_summary
      t.decimal :distance_miles, precision: 5, scale: 2, null: false, default: 1.2
      t.string :badge_label
      t.decimal :member_audit_score, precision: 3, scale: 2, null: false, default: 5.0
      t.string :address
      t.st_point :coordinates, geographic: true, srid: 4326
      t.string :ein_number
      t.string :verification_status, null: false, default: "verified"
      t.integer :surplus_nourishment_lbs_monthly, null: false, default: 0
      t.decimal :staff_hours_reclaimed_weekly, precision: 5, scale: 1, null: false, default: 0.0
      t.string :category_keys, array: true, null: false, default: []
      t.integer :display_order, null: false, default: 0

      t.timestamps
    end

    add_index :hubs, :slug, unique: true
    add_index :hubs, :coordinates, using: :gist
    add_index :hubs, :category_keys, using: :gin
  end
end
