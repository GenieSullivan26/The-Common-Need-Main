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

    route = OsrmRoutingService.new.compute_route
    delivery = Delivery.create!(
      care_basket: @care_basket,
      user: @user || @care_basket.user,
      batch_code: "BATCH #OAK-#{rand(500..999)}",
      shift_code: "SHIFT #OAK-409",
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
      milestone_step: 2,
      state: "hubs_loaded"
    )

    Result.new(success?: true, delivery: delivery)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end
end
