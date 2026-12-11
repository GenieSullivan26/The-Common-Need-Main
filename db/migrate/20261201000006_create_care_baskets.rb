# frozen_string_literal: true

class CreateCareBaskets < ActiveRecord::Migration[8.0]
  def change
    create_table :care_baskets do |t|
      t.references :user, foreign_key: true
      t.boolean :bring_up_porch_steps, null: false, default: true
      t.boolean :wait_60s_at_door, null: false, default: true
      t.integer :total_meals, null: false, default: 0
      t.integer :total_protective_items, null: false, default: 0
      t.decimal :total_weight_lbs, precision: 6, scale: 2, null: false, default: 0.0
      t.string :routing_node_code, null: false, default: "#OAK-01"
      t.string :access_principle, null: false, default: "UNCONDITIONAL SOLIDARITY"
      t.string :state, null: false, default: "open"

      t.timestamps
    end

    create_table :care_basket_items do |t|
      t.references :care_basket, null: false, foreign_key: true
      t.references :service_item, foreign_key: true
      t.string :item_name, null: false
      t.string :hub_label
      t.string :badge_summary, null: false, default: "Solidarity Share"
      t.string :stepper_key
      t.integer :quantity, null: false, default: 1
      t.integer :meals_count, null: false, default: 0
      t.decimal :weight_lbs, precision: 6, scale: 2, null: false, default: 0.0
      t.integer :protective_gear_count, null: false, default: 0

      t.timestamps
    end
  end
end
