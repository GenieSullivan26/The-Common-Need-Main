# frozen_string_literal: true

module Admin
  class LocalBallotsController < ApplicationController
    def index
      authorize GovernanceProposal, :index?
      render json: { ballots: GovernanceProposal.local_node.order(:id).as_json }
    end

    def create
      authorize GovernanceProposal, :create?
      proposal = GovernanceProposal.create!(
        reference_code: params[:reference_code].presence || "LOCAL BALLOT #OAK-#{rand(10..99)}",
        scope_type: "local_node",
        title: params[:title],
        body: params[:body],
        node_code: current_local_node_code
      )
      render json: { ballot: proposal.as_json }, status: :created
    rescue ActiveRecord::RecordInvalid => e
      render json: { error: e.record.errors.full_messages.join(", ") }, status: :unprocessable_entity
    end

    def vote
      proposal = GovernanceProposal.find(params[:id])
      authorize proposal, :vote?
      proposal.cast_vote!(user: Current.user, direction: params[:direction] || "support")
      render json: { status: "recorded", id: proposal.id, support_votes_count: proposal.reload.support_votes_count }
    end
  end
end
