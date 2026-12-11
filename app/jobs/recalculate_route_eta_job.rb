# frozen_string_literal: true

class RecalculateRouteEtaJob < ApplicationJob
  queue_as :default

  def perform(delivery_id, stop_number = 2)
    delivery = Delivery.find_by(id: delivery_id)
    routing = OsrmRoutingService.new
    recalculated = routing.recalculate_after_stop_confirmation(stop_number: stop_number)

    if delivery
      delivery.narrow_window_after_stop_2! if stop_number.to_i == 2
      delivery.complete_delivery! if stop_number.to_i >= 3 && delivery.may_complete_delivery?
    end

    shift_code = delivery&.shift_code&.delete_prefix("SHIFT #") || "OAK-409"
    DeliveryWindowChannel.broadcast_window_update(
      shift_code: shift_code,
      stop_number: stop_number,
      narrowed: stop_number.to_i >= 2
    )

    recalculated
  end
end
