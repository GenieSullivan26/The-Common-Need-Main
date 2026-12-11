# frozen_string_literal: true

class ClaimVolunteerShiftService
  Result = Struct.new(:success?, :timebank_entry, :reassigned_deliveries_count, :error, keyword_init: true)

  def initialize(timebank_entry:, user:)
    @timebank_entry = timebank_entry
    @user = user
  end

  def call
    return Result.new(success?: false, error: "Shift not found") unless @timebank_entry
    return Result.new(success?: false, error: "Volunteer user is required") unless @user

    reassigned = 0
    ActiveRecord::Base.transaction do
      @timebank_entry.update!(user: @user)
      @timebank_entry.claim! if @timebank_entry.may_claim?

      pending_on_loop = Delivery.where(assigned_loop_key: @timebank_entry.loop_key)
                                .where.not(state: "delivered")
      pending_on_loop.find_each do |delivery|
        delivery.update!(volunteer: @user, assigned_volunteer_name: @user.name)
        reassigned += 1
      end
    end

    Rails.cache.delete("federation_telemetry:aggregate") if defined?(Rails) && Rails.respond_to?(:cache) && Rails.cache
    Rails.cache.delete("local_node_analytics:#{CommonNeed.local_node_code}") if defined?(Rails) && Rails.respond_to?(:cache) && Rails.cache

    SolidarityMeshChannel.broadcast_shift_claimed(@timebank_entry.reload)
    Result.new(success?: true, timebank_entry: @timebank_entry.reload, reassigned_deliveries_count: reassigned)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end
end
