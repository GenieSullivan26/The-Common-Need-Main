# frozen_string_literal: true

class VerifyAndStageCratesService
  Result = Struct.new(:success?, :delivery, :route_stop, :all_partners_staged, :error, keyword_init: true)

  def initialize(delivery:, user:, route_stop_id: nil, hub_slug: nil)
    @delivery = delivery
    @user = user
    @route_stop_id = route_stop_id
    @hub_slug = hub_slug.presence
  end

  def call
    return Result.new(success?: false, error: "Delivery batch not found") unless @delivery

    target_stop = resolve_target_stop
    ActiveRecord::Base.transaction do
      if target_stop
        target_stop.mark_partner_staged!(by: @user)
        decrement_inventory_for_stop!(target_stop)
        target_stop.update!(
          manifest_summary: "🟢 Crates Staged at Loading Ramp • Ready for #{@delivery.volunteer_display_name}",
          scheduled_window: "Staged #{Time.current.strftime('%-I:%M %p')}"
        )
      else
        @delivery.pickup_stops.each { |s| s.mark_partner_staged!(by: @user) }
      end

      if @delivery.all_partners_staged? || @delivery.pickup_stops.empty?
        @delivery.update!(crates_staged_at_ramp: true, volunteer_dispatched_at: Time.current)
        @delivery.mark_ready_for_pickup! if @delivery.may_mark_ready_for_pickup?
      end

      @delivery.recompute_dynamic_window_from_stops! if @delivery.pickup_stops.any?
    end

    if target_stop
      SolidarityMeshChannel.broadcast_partner_staged(@delivery.reload, target_stop.reload)
    end

    Result.new(
      success?: true,
      delivery: @delivery.reload,
      route_stop: target_stop&.reload,
      all_partners_staged: @delivery.all_partners_staged?
    )
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end

  private

  def resolve_target_stop
    return @delivery.route_stops.find_by(id: @route_stop_id) if @route_stop_id.present?

    if @hub_slug.present?
      return @delivery.pickup_stops.joins(:hub).find_by(hubs: { slug: @hub_slug })
    end

    @delivery.pickup_stops.find_by(partner_staged: false) || @delivery.pickup_stops.first
  end

  def decrement_inventory_for_stop!(stop)
    Array(stop.items_manifest).each do |entry|
      service_item_id = entry["service_item_id"] || entry[:service_item_id]
      qty = (entry["quantity"] || entry[:quantity] || 1).to_i
      next if service_item_id.blank? || qty <= 0

      item = ServiceItem.find_by(id: service_item_id)
      next unless item

      next_stock = [item.stock_quantity.to_i - qty, 0].max
      item.update!(stock_quantity: next_stock)
      if next_stock.zero? && item.may_deplete_stock?
        item.deplete_stock!
      elsif next_stock <= 5 && item.may_mark_low_stock?
        item.mark_low_stock!
      end
      SolidarityMeshChannel.broadcast_surplus_updated(item, action: "updated")
    end
  end
end
