# frozen_string_literal: true

class CreateModerationFlags < ActiveRecord::Migration[8.0]
  def change
    create_table :moderation_flags do |t|
      t.string :title, null: false
      t.string :reason, null: false
      t.string :reported_by_role, null: false, default: "volunteer"
      t.string :status, null: false, default: "open"
      t.references :resolved_by, foreign_key: { to_table: :users }
      t.datetime :resolved_at
      t.string :node_code, null: false, default: "#OAK-01"

      t.timestamps
    end
  end
end
