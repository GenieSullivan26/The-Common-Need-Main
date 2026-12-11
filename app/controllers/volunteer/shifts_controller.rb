# frozen_string_literal: true

module Volunteer
  class ShiftsController < ApplicationController
    def index
      authorize TimebankEntry, :index?
      shifts = TimebankEntry.order(:id)
      render json: {
        node_code: current_local_node_code,
        shifts: shifts.map do |s|
          {
            id: s.shift_code,
            title: s.shift_title,
            subtitle: s.pickup_address,
            status: s.claimed? || s.completed? ? "Signed Up ✓" : "Open"
          }
        end
      }
    end

    def claim_shift
      shift = TimebankEntry.find_by(shift_code: params[:id]) || TimebankEntry.find(params[:id])
      authorize shift, :claim?
      result = ClaimVolunteerShiftService.new(timebank_entry: shift, user: Current.user).call

      if result.success?
        render json: {
          status: "claimed",
          shift_id: shift.shift_code,
          badge: "Signed Up ✓",
          reassigned_deliveries_count: result.reassigned_deliveries_count,
          shift: result.timebank_entry.as_mesh_payload
        }
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end
  end
end
