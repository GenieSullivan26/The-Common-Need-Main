# frozen_string_literal: true

module Volunteer
  class RoutesController < ApplicationController
    allow_unauthenticated_access only: [:offline_bundle]

    def index
      authorize Delivery, :index?
      deliveries = Delivery.includes(:route_stops).order(:id)
      render json: {
        batch_code: deliveries.first&.batch_code || CommonNeed::DEFAULT_BATCH_CODE,
        loop_title: deliveries.first&.route_title || CommonNeed::DEFAULT_LOOP_TITLE,
        offline_ready: true,
        deliveries: deliveries.map { |d| { id: d.id, batch_code: d.batch_code, route_title: d.route_title, state: d.state } }
      }
    end

    def show
      delivery = find_delivery
      authorize delivery, :show?
      render json: OsrmRoutingService.new.offline_bundle_payload(
        batch_code: delivery&.batch_code || CommonNeed::DEFAULT_BATCH_CODE,
        route_title: delivery&.route_title || CommonNeed::DEFAULT_LOOP_TITLE
      )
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
        Delivery.first
    end
  end
end
