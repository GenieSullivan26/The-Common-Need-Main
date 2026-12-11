# frozen_string_literal: true

class AddCrossPwaFulfillmentFields < ActiveRecord::Migration[8.0]
  def change
    add_reference :care_basket_items, :hub, foreign_key: true
    add_reference :care_basket_items, :partner_organization, foreign_key: true
    add_column :care_basket_items, :hub_slug, :string

    add_reference :route_stops, :partner_organization, foreign_key: true
    add_reference :route_stops, :staged_by, foreign_key: { to_table: :users }
    add_column :route_stops, :items_manifest, :jsonb, null: false, default: []
    add_column :route_stops, :partner_staged, :boolean, null: false, default: false
    add_column :route_stops, :partner_staged_at, :datetime

    add_column :deliveries, :assigned_volunteer_name, :string, null: false, default: "Marcus Vance"
    add_column :deliveries, :assigned_loop_key, :string, null: false, default: "east_oakland"
    add_column :deliveries, :partner_notified_at, :datetime
    add_column :deliveries, :volunteer_dispatched_at, :datetime

    add_column :timebank_entries, :loop_key, :string, null: false, default: "east_oakland"
    add_column :timebank_entries, :covered_hub_slugs, :string, array: true, null: false, default: []
  end
end
