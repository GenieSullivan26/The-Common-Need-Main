# frozen_string_literal: true

class CreateGovernanceProposalsAndVotes < ActiveRecord::Migration[8.0]
  def change
    create_table :governance_proposals do |t|
      t.string :reference_code, null: false
      t.string :scope_type, null: false, default: "local_member"
      t.string :title, null: false
      t.text :body, null: false
      t.string :quorum_label, null: false, default: "Quorum: 90% Met"
      t.integer :support_votes_count, null: false, default: 0
      t.integer :oppose_votes_count, null: false, default: 0
      t.string :node_code, null: false, default: "#OAK-01"
      t.string :state, null: false, default: "open"

      t.timestamps
    end

    add_index :governance_proposals, :reference_code, unique: true
    add_index :governance_proposals, :scope_type

    create_table :governance_votes do |t|
      t.references :governance_proposal, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :direction, null: false

      t.timestamps
    end

    add_index :governance_votes, [:governance_proposal_id, :user_id], unique: true, name: "index_governance_votes_one_member_one_vote"
  end
end
