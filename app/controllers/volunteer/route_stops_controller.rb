# frozen_string_literal: true

module Volunteer
  class RouteStopsController < ApplicationController
    def confirm_stop
      delivery = Delivery.find_by("batch_code ILIKE ?", "%#{params[:route_id]}%") || Delivery.first!
      authorize delivery, :confirm_stop?

      stop_number = (params[:id] || params[:stop_number] || 2).to_i
      result = ConfirmStopService.new(delivery: delivery, stop_number: stop_number, user: Current.user).call

      if result.success?
        render json: {
          status: "confirmed",
          stop_number: stop_number,
          stops_counter_label: "#{result.delivery.completed_stops_count}/#{result.delivery.route_stops.count + 1} Stops Done",
          delivery_window_broadcast: result.recalculated
        }
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end
  end
end
