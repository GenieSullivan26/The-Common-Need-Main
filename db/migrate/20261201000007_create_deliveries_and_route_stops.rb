# frozen_string_literal: true

class CreateDeliveriesAndRouteStops < ActiveRecord::Migration[8.0]
  def change
    create_table :deliveries do |t|
      t.references :care_basket, foreign_key: true
      t.references :user, foreign_key: true
      t.references :volunteer, foreign_key: { to_table: :users }
      t.string :batch_code, null: false, default: "BATCH #OAK-409"
      t.string :shift_code, null: false, default: "SHIFT #OAK-409"
      t.string :route_title, null: false, default: "Deep East Oakland → Fruitvale Loop"
      t.datetime :window_start_at
      t.datetime :window_end_at
      t.string :window_headline, null: false, default: "Window: 2:35 PM – 2:50 PM (2 Stops Away)"
      t.string :expanded_window_title, null: false, default: "Arriving Today, 2:35 PM – 2:50 PM"
      t.string :expanded_stops_away, null: false, default: "● Your household is 2 stops away (Stop #3 of 4 on Volunteer Marcus's route)"
      t.boolean :narrowed, null: false, default: false
      t.boolean :bring_up_porch_steps, null: false, default: true
      t.boolean :wait_60s_at_door, null: false, default: true
      t.string :handoff_instructions, null: false, default: "Handoff: Walk up 4 porch steps & wait 60s"
      t.string :dropoff_block_label, null: false, default: "1400 Block of 62nd Ave"
      t.st_point :dropoff_coordinates, geographic: true, srid: 4326
      t.integer :total_duration_minutes, null: false, default: 42
      t.decimal :total_distance_miles, precision: 5, scale: 2, null: false, default: 4.6
      t.text :osrm_polyline
      t.jsonb :osrm_maneuvers, null: false, default: []
      t.integer :milestone_step, null: false, default: 2
      t.boolean :crates_staged_at_ramp, null: false, default: false
      t.string :state, null: false, default: "hubs_loaded"

      t.timestamps
    end

    add_index :deliveries, :dropoff_coordinates, using: :gist
    add_index :deliveries, :batch_code, unique: true

    create_table :route_stops do |t|
      t.references :delivery, null: false, foreign_key: true
      t.references :hub, foreign_key: true
      t.integer :stop_number, null: false
      t.string :stop_type, null: false, default: "pickup"
      t.string :title, null: false
      t.string :subtitle
      t.string :address_label
      t.string :manifest_summary
      t.string :parcel_summary
      t.string :window_recalc_note
      t.string :confirmed_badge_text
      t.string :button_label
      t.string :handoff_note
      t.string :scheduled_window
      t.datetime :confirmed_at
      t.st_point :coordinates, geographic: true, srid: 4326
      t.string :state, null: false, default: "pending"

      t.timestamps
    end

    add_index :route_stops, :coordinates, using: :gist
    add_index :route_stops, [:delivery_id, :stop_number], unique: true
  end
end
