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

    if stop.dropoff?
      stop.complete! if stop.may_complete?
      @delivery.complete_delivery! if @delivery.may_complete_delivery?
      @delivery.care_basket&.mark_fulfilled! if @delivery.care_basket&.may_mark_fulfilled?
      record_zero_knowledge_completion!
    else
      stop.mark_partner_staged!(by: @user) unless stop.partner_staged?
      stop.confirm! if stop.may_confirm?
      @delivery.recompute_dynamic_window_from_stops!
    end

    recalculated = RecalculateRouteEtaJob.perform_now(@delivery.id, @stop_number)

    if stop.dropoff?
      SolidarityMeshChannel.broadcast_delivery_completed(@delivery.reload)
    else
      SolidarityMeshChannel.broadcast_stop_confirmed(@delivery.reload, stop.reload)
    end

    Result.new(success?: true, route_stop: stop.reload, delivery: @delivery.reload, recalculated: recalculated)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end

  private

  def record_zero_knowledge_completion!
    node = FederatedNode.find_by(node_code: CommonNeed.local_node_code)
    if node
      weight_lbs = [@delivery.care_basket&.total_weight_lbs.to_f.round, 15].max
      node.update!(
        households_served_monthly: node.households_served_monthly.to_i + 1,
        surplus_rescued_lbs: node.surplus_rescued_lbs.to_i + weight_lbs,
        household_pii_bytes_on_hub: 0,
        last_synced_at: Time.current
      )
    end

    Rails.cache.delete("federation_telemetry:aggregate") if defined?(Rails) && Rails.respond_to?(:cache) && Rails.cache
    Rails.cache.delete("local_node_analytics:#{CommonNeed.local_node_code}") if defined?(Rails) && Rails.respond_to?(:cache) && Rails.cache

    telemetry = SyncFederatedNodesJob.perform_now
    SolidarityMeshChannel.broadcast_telemetry_update(telemetry) if telemetry
  end
end
