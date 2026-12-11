# frozen_string_literal: true

class GovernanceVote < ApplicationRecord
  belongs_to :governance_proposal
  belongs_to :user

  validates :direction, inclusion: { in: %w[support oppose] }
  validates :user_id, uniqueness: { scope: :governance_proposal_id }
end
