# frozen_string_literal: true

class ClaimVolunteerShiftService
  Result = Struct.new(:success?, :timebank_entry, :error, keyword_init: true)

  def initialize(timebank_entry:, user:)
    @timebank_entry = timebank_entry
    @user = user
  end

  def call
    return Result.new(success?: false, error: "Shift not found") unless @timebank_entry
    return Result.new(success?: false, error: "Volunteer user is required") unless @user

    @timebank_entry.update!(user: @user)
    @timebank_entry.claim! if @timebank_entry.may_claim?
    Result.new(success?: true, timebank_entry: @timebank_entry)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end
end
