# frozen_string_literal: true

class RecalculateRouteEtaJob < ApplicationJob
  queue_as :default

  def perform(delivery_id, stop_number = 2)
    delivery = Delivery.find_by(id: delivery_id)
    routing = OsrmRoutingService.new
    recalculated = routing.recalculate_after_stop_confirmation(stop_number: stop_number)

    if delivery
      stop = delivery.route_stops.find_by(stop_number: stop_number.to_i)
      if stop&.dropoff?
        delivery.complete_delivery! if delivery.may_complete_delivery?
      elsif stop_number.to_i == 2 && delivery.pickup_stops.count <= 2
        delivery.narrow_window_after_stop_2!
      elsif delivery.all_pickups_confirmed?
        delivery.recompute_dynamic_window_from_stops!
      end
    end

    shift_code = delivery&.shift_code&.delete_prefix("SHIFT #") || "OAK-409"
    DeliveryWindowChannel.broadcast_window_update(
      shift_code: shift_code,
      stop_number: stop_number,
      narrowed: delivery ? (delivery.narrowed? || delivery.delivered?) : stop_number.to_i >= 2
    )

    recalculated
  end
end
