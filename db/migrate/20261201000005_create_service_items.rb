# frozen_string_literal: true

class CreateServiceItems < ActiveRecord::Migration[8.0]
  def change
    create_table :service_items do |t|
      t.references :hub, null: false, foreign_key: true
      t.references :created_by, foreign_key: { to_table: :users }
      t.string :category_key, null: false
      t.string :category_chip, null: false
      t.string :title, null: false
      t.string :dietary_and_safety_tags
      t.string :yield_summary
      t.integer :stock_quantity, null: false, default: 20
      t.integer :meals_count, null: false, default: 0
      t.decimal :weight_lbs, precision: 6, scale: 2, null: false, default: 0.0
      t.integer :protective_gear_count, null: false, default: 0
      t.string :interaction_mode, null: false, default: "add_share"
      t.string :stepper_key
      t.integer :initial_qty, null: false, default: 1
      t.string :cta_label, null: false, default: "+ Add Share"
      t.string :basket_item_name
      t.string :basket_hub_label
      t.string :paperwork_template_name
      t.boolean :live_surplus, null: false, default: false
      t.st_point :pickup_coordinates, geographic: true, srid: 4326
      t.string :state, null: false, default: "available"
      t.integer :display_order, null: false, default: 0

      t.timestamps
    end

    add_index :service_items, :category_key
    add_index :service_items, :pickup_coordinates, using: :gist
  end
end
