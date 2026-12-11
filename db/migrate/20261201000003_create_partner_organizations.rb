# frozen_string_literal: true

class CreatePartnerOrganizations < ActiveRecord::Migration[8.0]
  def change
    create_table :partner_organizations do |t|
      t.string :name, null: false
      t.string :ein_number, null: false
      t.string :hub_address, null: false
      t.boolean :collective_charter_accepted, null: false, default: false
      t.string :node_code, null: false, default: "#OAK-01"
      t.integer :verification_status, null: false, default: 0
      t.references :owner, foreign_key: { to_table: :users }
      t.references :verified_by, foreign_key: { to_table: :users }
      t.datetime :verified_at

      t.timestamps
    end

    add_index :partner_organizations, :ein_number, unique: true
    add_index :partner_organizations, :verification_status
  end
end
