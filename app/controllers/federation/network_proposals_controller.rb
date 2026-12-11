# frozen_string_literal: true

module Federation
  class NetworkProposalsController < ApplicationController
    def index
      authorize GovernanceProposal, :index?
      render json: { proposals: GovernanceProposal.network_federation.order(:id).as_json }
    end

    def vote
      proposal = GovernanceProposal.find(params[:id])
      authorize proposal, :vote?
      proposal.cast_vote!(user: Current.user, direction: params[:direction] || "support")
      render json: {
        status: "recorded",
        id: proposal.id,
        support_votes_count: proposal.reload.support_votes_count,
        oppose_votes_count: proposal.oppose_votes_count
      }
    end
  end
end
