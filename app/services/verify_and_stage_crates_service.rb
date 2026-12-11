# frozen_string_literal: true

class VerifyAndStageCratesService
  Result = Struct.new(:success?, :delivery, :error, keyword_init: true)

  def initialize(delivery:, user:)
    @delivery = delivery
    @user = user
  end

  def call
    return Result.new(success?: false, error: "Delivery batch not found") unless @delivery

    @delivery.update!(crates_staged_at_ramp: true)
    @delivery.load_hubs! if @delivery.may_load_hubs?
    Result.new(success?: true, delivery: @delivery)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end
end
