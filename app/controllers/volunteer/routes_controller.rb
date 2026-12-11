# frozen_string_literal: true

module Volunteer
  class RoutesController < ApplicationController
    allow_unauthenticated_access only: [:offline_bundle]

    def index
      authorize Delivery, :index?
      loop_key = params[:loop_key].to_s.strip.presence
      deliveries = Delivery.includes(:volunteer, route_stops: %i[hub partner_organization]).order(id: :desc)
      deliveries = deliveries.where(assigned_loop_key: loop_key) if loop_key && loop_key != "all"

      render json: {
        loop_key: loop_key || "all",
        batch_code: deliveries.first&.batch_code || CommonNeed::DEFAULT_BATCH_CODE,
        loop_title: deliveries.first&.route_title || CommonNeed::DEFAULT_LOOP_TITLE,
        offline_ready: true,
        deliveries: deliveries.map(&:as_mesh_payload)
      }
    end

    def show
      delivery = find_delivery
      authorize delivery, :show?
      render json: OsrmRoutingService.new.offline_bundle_payload(
        batch_code: delivery&.batch_code || CommonNeed::DEFAULT_BATCH_CODE,
        route_title: delivery&.route_title || CommonNeed::DEFAULT_LOOP_TITLE
      ).merge(delivery: delivery&.as_mesh_payload)
    end

    def offline_bundle
      authorize Delivery, :offline_bundle?
      delivery = find_delivery
      render json: OsrmRoutingService.new.offline_bundle_payload(
        batch_code: delivery&.batch_code || CommonNeed::DEFAULT_BATCH_CODE,
        route_title: delivery&.route_title || CommonNeed::DEFAULT_LOOP_TITLE
      )
    end

    private

    def find_delivery
      code = params[:id].to_s
      Delivery.find_by(id: code) ||
        Delivery.find_by("batch_code ILIKE ?", "%#{code}%") ||
        Delivery.order(id: :desc).first
    end
  end
end
