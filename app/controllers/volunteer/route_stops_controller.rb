# frozen_string_literal: true

module Volunteer
  class RouteStopsController < ApplicationController
    def confirm_stop
      delivery = Delivery.find_by(id: params[:route_id]) ||
                 Delivery.find_by(batch_code: params[:route_id]) ||
                 Delivery.find_by("batch_code ILIKE ?", "%#{params[:route_id]}%") ||
                 Delivery.order(id: :desc).first!
      authorize delivery, :confirm_stop?

      stop_number = (params[:id] || params[:stop_number] || 2).to_i
      result = ConfirmStopService.new(delivery: delivery, stop_number: stop_number, user: Current.user).call

      if result.success?
        total_stops = [result.delivery.route_stops.count, 1].max
        render json: {
          status: result.route_stop.dropoff? ? "delivered" : "confirmed",
          stop_number: stop_number,
          stops_counter_label: "#{result.delivery.completed_stops_count}/#{total_stops} Stops Done",
          delivery_window_broadcast: result.recalculated,
          route_stop: result.route_stop.as_mesh_payload,
          delivery: result.delivery.as_mesh_payload
        }
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end
  end
end
