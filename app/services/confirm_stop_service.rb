# frozen_string_literal: true

class ConfirmStopService
  Result = Struct.new(:success?, :route_stop, :delivery, :recalculated, :error, keyword_init: true)

  def initialize(delivery:, stop_number:, user: nil)
    @delivery = delivery
    @stop_number = stop_number.to_i
    @user = user
  end

  def call
    stop = @delivery.route_stops.find_by(stop_number: @stop_number)
    return Result.new(success?: false, error: "Route stop ##{@stop_number} not found") unless stop

    if stop.stop_type == "dropoff"
      stop.complete! if stop.may_complete?
      @delivery.complete_delivery! if @delivery.may_complete_delivery?
    else
      stop.confirm! if stop.may_confirm?
    end

    recalculated = RecalculateRouteEtaJob.perform_now(@delivery.id, @stop_number)
    Result.new(success?: true, route_stop: stop, delivery: @delivery.reload, recalculated: recalculated)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end
end
