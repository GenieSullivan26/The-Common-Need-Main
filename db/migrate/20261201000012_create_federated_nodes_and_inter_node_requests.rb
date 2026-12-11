# frozen_string_literal: true

class CreateFederatedNodesAndInterNodeRequests < ActiveRecord::Migration[8.0]
  def change
    create_table :federated_nodes do |t|
      t.string :node_code, null: false
      t.string :name, null: false
      t.string :domain, null: false
      t.string :deployment_mode, null: false, default: "Standalone Sovereign Docker"
      t.string :osrm_region, null: false, default: "Bay Area / NorCal OSRM"
      t.string :federation_peer_token
      t.integer :active_hubs_count, null: false, default: 4
      t.integer :households_served_monthly, null: false, default: 312
      t.decimal :shift_fill_rate_pct, precision: 5, scale: 2, null: false, default: 94.2
      t.integer :surplus_rescued_lbs, null: false, default: 1840
      t.integer :latency_ms, null: false, default: 18
      t.integer :household_pii_bytes_on_hub, null: false, default: 0
      t.datetime :last_synced_at
      t.string :state, null: false, default: "healthy"

      t.timestamps
    end

    add_index :federated_nodes, :node_code, unique: true
    add_index :federated_nodes, :domain, unique: true
    add_check_constraint :federated_nodes, "household_pii_bytes_on_hub = 0", name: "chk_federated_nodes_zero_pii"

    create_table :inter_node_requests do |t|
      t.string :request_code, null: false
      t.string :requesting_node_code, null: false
      t.string :requesting_node_name, null: false
      t.string :source_node_codes, array: true, null: false, default: ["#OAK-01", "#BER-04"]
      t.string :request_type, null: false, default: "surplus"
      t.string :priority, null: false, default: "HIGH PRIORITY"
      t.text :need_summary, null: false
      t.datetime :dispatched_at
      t.string :state, null: false, default: "open"

      t.timestamps
    end

    add_index :inter_node_requests, :request_code, unique: true
  end
end
