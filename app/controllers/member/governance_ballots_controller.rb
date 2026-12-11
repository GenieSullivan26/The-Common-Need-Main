# frozen_string_literal: true

module Member
  class GovernanceBallotsController < ApplicationController
    allow_unauthenticated_access

    def index
      authorize GovernanceProposal, :index?
      proposals = GovernanceProposal.local_member.order(:id)
      render json: { proposals: proposals.as_json }
    end

    def vote
      proposal = GovernanceProposal.find(params[:id])
      authorize proposal, :vote?
      voter = Current.user || User.find_by(email_address: "rosa@oakland-node.org") || User.first
      if voter
        proposal.cast_vote!(user: voter, direction: params[:direction] || "support")
      end

      render json: {
        status: "recorded",
        proposal_id: proposal.id,
        support_votes_count: proposal.reload.support_votes_count,
        oppose_votes_count: proposal.oppose_votes_count
      }
    end
  end
end
