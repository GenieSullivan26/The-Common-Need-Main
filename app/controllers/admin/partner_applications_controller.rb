# frozen_string_literal: true

module Admin
  class PartnerApplicationsController < ApplicationController
    def index
      authorize PartnerOrganization, :index?
      render json: { partner_organizations: PartnerOrganization.order(:created_at).as_json }
    end

    def create
      authorize PartnerOrganization, :create?
      org = PartnerOrganization.create!(
        name: params[:name],
        ein_number: params[:ein_number],
        hub_address: params[:hub_address],
        collective_charter_accepted: params.fetch(:collective_charter_accepted, true),
        node_code: current_local_node_code,
        verification_status: :pending
      )
      render json: { status: "pending", partner_organization: org.as_json }, status: :created
    rescue ActiveRecord::RecordInvalid => e
      render json: { error: e.record.errors.full_messages.join(", ") }, status: :unprocessable_entity
    end

    def approve
      org = PartnerOrganization.find(params[:id])
      authorize org, :approve?
      org.verify!(by: Current.user)
      Rails.cache.delete("local_node_analytics:#{CommonNeed.local_node_code}") if defined?(Rails) && Rails.respond_to?(:cache) && Rails.cache
      SolidarityMeshChannel.broadcast_partner_approved(org)
      render json: { status: "verified", id: org.id, name: org.name, verified_by_id: Current.user.id, verified_at: org.verified_at }
    end

    def suspend
      org = PartnerOrganization.find(params[:id])
      authorize org, :suspend?
      org.suspend!
      render json: { status: "suspended", id: org.id }
    end
  end
end
