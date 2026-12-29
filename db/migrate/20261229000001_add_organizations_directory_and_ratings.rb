# frozen_string_literal: true

class AddOrganizationsDirectoryAndRatings < ActiveRecord::Migration[8.0]
  def change
    add_column :hubs, :node_code, :string, null: false, default: "#OAK-01"
    add_column :hubs, :description, :text
    add_column :hubs, :governance_model, :string
    add_column :hubs, :hours_summary, :string
    add_column :hubs, :languages_spoken, :string, array: true, null: false, default: []
    add_column :hubs, :accessibility_features, :string, array: true, null: false, default: []
    add_column :hubs, :community_services, :string, array: true, null: false, default: []
    add_column :hubs, :contact_channel, :string
    add_column :hubs, :ratings_count, :integer, null: false, default: 0

    add_index :hubs, :node_code

    create_table :organization_ratings do |t|
      t.references :hub, null: false, foreign_key: true
      t.references :user, foreign_key: true
      t.string :reviewer_alias, null: false, default: "Community Neighbor"
      t.integer :score, null: false
      t.text :comment
      t.string :tags, array: true, null: false, default: []
      t.string :node_code, null: false, default: "#OAK-01"

      t.timestamps
    end

    add_check_constraint :organization_ratings,
                         "score >= 1 AND score <= 5",
                         name: "chk_organization_ratings_score_range"
    add_index :organization_ratings, %i[hub_id created_at]
    add_index :organization_ratings, :node_code
    add_index :organization_ratings, %i[hub_id user_id], unique: true, where: "user_id IS NOT NULL"
  end
end
