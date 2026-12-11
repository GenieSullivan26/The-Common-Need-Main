# frozen_string_literal: true

class CreateUsersAndSessions < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
      t.string :email_address, null: false
      t.string :password_digest, null: false
      t.string :name, null: false
      t.string :address
      t.string :node_code, null: false, default: "#OAK-01"
      t.string :primary_role, null: false, default: "member"
      t.string :roles, array: true, null: false, default: ["member"]

      t.timestamps
    end

    add_index :users, :email_address, unique: true
    add_index :users, :roles, using: :gin

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :ip_address
      t.string :user_agent

      t.timestamps
    end
  end
end
