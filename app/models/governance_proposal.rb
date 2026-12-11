# frozen_string_literal: true

class GovernanceProposal < ApplicationRecord
  SCOPE_TYPES = %w[local_member local_node network_federation].freeze

  has_many :governance_votes, dependent: :destroy

  validates :reference_code, presence: true, uniqueness: true
  validates :scope_type, inclusion: { in: SCOPE_TYPES }
  validates :title, presence: true
  validates :body, presence: true

  scope :local_member, -> { where(scope_type: "local_member") }
  scope :local_node, -> { where(scope_type: "local_node") }
  scope :network_federation, -> { where(scope_type: "network_federation") }

  def cast_vote!(user:, direction:)
    normalized = direction.to_s == "oppose" ? "oppose" : "support"
    transaction do
      vote = governance_votes.find_or_initialize_by(user: user)
      previous = vote.persisted? ? vote.direction : nil
      vote.update!(direction: normalized)

      if previous != normalized
        increment!(:support_votes_count) if normalized == "support"
        increment!(:oppose_votes_count) if normalized == "oppose"
        decrement!(:support_votes_count) if previous == "support"
        decrement!(:oppose_votes_count) if previous == "oppose"
      end
      vote
    end
  end
end
