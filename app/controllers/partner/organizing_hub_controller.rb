# frozen_string_literal: true

module Partner
  class OrganizingHubController < ApplicationController
    def show
      authorize :organizing_hub, :show?
      service = CommunityOrganizingService.new(node_code: current_local_node_code)
      render json: service.overview_bundle
    end

    def create_cohort
      authorize :organizing_hub, :create_cohort?
      service = CommunityOrganizingService.new(node_code: current_local_node_code)
      payload = service.schedule_popular_ed_cohort(
        title: params[:title],
        session_type: params[:session_type].presence || "Study Circle",
        day: params[:day].presence || "Sat Nov 7",
        location: params[:location].presence || "7800 MacArthur Blvd",
        sync_to_member_calendar: params[:sync_to_member_calendar] != false,
        published_by: Current.user
      )
      render json: payload, status: :created
    end

    def charter
      authorize :organizing_hub, :show?
      service = CommunityOrganizingService.new(node_code: current_local_node_code)
      render json: service.build_charter_packet(
        collective_name: params[:collective_name],
        collective_type: params[:collective_type].presence || "Mutual Aid Collective",
        decision_model: params[:decision_model].presence || "Modified Consensus + 1 Member = 1 Vote"
      )
    end
  end
end
