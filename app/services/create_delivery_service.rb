# frozen_string_literal: true

class CreateDeliveryService
  PROHIBITED_MEANS_TESTING_KEYS = %i[
    income
    household_income
    price
    price_cents
    payment_method
    credit_card
    stripe_token
    means_test
    eligibility_score
  ].freeze

  Result = Struct.new(:success?, :delivery, :error, keyword_init: true)

  def initialize(care_basket:, user: nil, params: {})
    @care_basket = care_basket
    @user = user
    @params = params.respond_to?(:to_h) ? params.to_h : {}
  end

  def call
    present_forbidden = @params.keys.map(&:to_sym) & PROHIBITED_MEANS_TESTING_KEYS
    if present_forbidden.any?
      return Result.new(
        success?: false,
        error: "Means-testing or financial fields (#{present_forbidden.join(', ')}) are strictly prohibited."
      )
    end

    bring_steps = @params.fetch(:bring_up_porch_steps, @care_basket.bring_up_porch_steps)
    wait_60s = @params.fetch(:wait_60s_at_door, @care_basket.wait_60s_at_door)
    block_label = @params[:dropoff_block_label].to_s.strip
    block_label = "1400 Block of 62nd Ave" if block_label.empty?

    @care_basket.update!(bring_up_porch_steps: bring_steps, wait_60s_at_door: wait_60s)
    @care_basket.dispatch_courier! if @care_basket.may_dispatch_courier?

    basket_items = @care_basket.care_basket_items.includes(:hub, :partner_organization, :service_item).to_a
    grouped_by_hub = group_items_by_hub(basket_items)
    hub_slugs = grouped_by_hub.keys.map { |hub| hub&.slug }.compact

    assignment = VolunteerAssignmentService.new(hub_slugs: hub_slugs).call
    route = OsrmRoutingService.new.compute_route

    partner_names = grouped_by_hub.keys.compact.map(&:short_name)
    partner_summary = partner_names.any? ? partner_names.join(" & ") : "East Oakland Hub"

    delivery = nil
    ActiveRecord::Base.transaction do
      delivery = Delivery.create!(
        care_basket: @care_basket,
        user: @user || @care_basket.user,
        volunteer: assignment.volunteer,
        assigned_volunteer_name: assignment.volunteer_name,
        assigned_loop_key: assignment.loop_key,
        batch_code: next_unique_batch_code,
        shift_code: assignment.shift_code,
        route_title: assignment.route_title,
        bring_up_porch_steps: bring_steps,
        wait_60s_at_door: wait_60s,
        handoff_instructions: @care_basket.handoff_summary,
        dropoff_block_label: block_label,
        dropoff_coordinates: ApplicationRecord.point_from_lat_lng(
          @params[:latitude] || 37.7685,
          @params[:longitude] || -122.1960
        ),
        total_duration_minutes: route[:total_duration_minutes],
        total_distance_miles: route[:total_distance_miles],
        osrm_polyline: route[:polyline],
        osrm_maneuvers: route[:maneuvers],
        window_headline: "Order Sent to #{partner_summary} (0/#{[grouped_by_hub.size, 1].max} Staged)",
        expanded_window_title: "Partner Organization Pulling Your Items",
        expanded_stops_away: "● Routed to #{partner_summary} • #{assignment.volunteer_name} (#{assignment.shift_code}) matched for pickup",
        milestone_step: 1,
        crates_staged_at_ramp: false,
        partner_notified_at: Time.current,
        state: "awaiting_partner_staging"
      )

      build_route_stops!(delivery, grouped_by_hub, block_label)
    end

    SolidarityMeshChannel.broadcast_order_placed(delivery)
    Result.new(success?: true, delivery: delivery.reload)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end

  private

  def group_items_by_hub(basket_items)
    default_hub = Hub.find_by(slug: "east-oakland") || Hub.first
    if basket_items.empty?
      return default_hub ? { default_hub => [] } : {}
    end

    basket_items.group_by do |item|
      item.hub || Hub.find_by(slug: item.hub_slug) || default_hub
    end
  end

  def build_route_stops!(delivery, grouped_by_hub, block_label)
    stop_num = 1
    grouped_by_hub.each do |hub, items|
      manifest = items.map do |item|
        {
          "care_basket_item_id" => item.id,
          "service_item_id" => item.service_item_id,
          "item_name" => item.item_name,
          "quantity" => item.quantity.to_i,
          "weight_lbs" => item.weight_lbs.to_f,
          "badge_summary" => item.badge_summary
        }
      end
      items_text = items.map { |i| "#{i.quantity}x #{i.item_name}" }.join(", ")
      items_text = "Solidarity Care Parcel" if items_text.empty?

      delivery.route_stops.create!(
        hub: hub,
        partner_organization: hub&.partner_organization,
        stop_number: stop_num,
        stop_type: "pickup",
        title: hub&.title || "East Oakland Collective Pantry",
        subtitle: hub&.address || "7800 MacArthur Blvd, Oakland, CA",
        address_label: hub&.address,
        manifest_summary: "Awaiting Partner Staging • #{items_text}",
        parcel_summary: "Pull from Shelf: #{items_text}",
        items_manifest: manifest,
        partner_staged: false,
        scheduled_window: "Awaiting Staging",
        button_label: "✓ Confirm Pickup",
        coordinates: hub&.coordinates || ApplicationRecord.point_from_lat_lng(37.7651, -122.1755),
        state: "pending"
      )
      stop_num += 1
    end

    delivery.route_stops.create!(
      stop_number: stop_num,
      stop_type: "dropoff",
      title: "Member Household (#{block_label})",
      subtitle: delivery.handoff_instructions,
      address_label: block_label,
      handoff_note: delivery.handoff_instructions,
      scheduled_window: "2:35–2:50 PM",
      button_label: "✓ Complete Dropoff",
      coordinates: delivery.dropoff_coordinates,
      state: "pending"
    )
  end

  def next_unique_batch_code
    5.times do
      candidate = "BATCH #OAK-#{rand(500..999)}"
      return candidate unless Delivery.exists?(batch_code: candidate)
    end
    "BATCH #OAK-#{Time.current.to_i % 10_000}"
  end
end
