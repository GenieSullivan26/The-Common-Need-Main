# frozen_string_literal: true

module Partner
  class DashboardController < ApplicationController
    def show
      authorize :partner_organization, :manage_hub?
      hub = Hub.verified_hubs.ordered.first
      render json: {
        node_code: current_local_node_code,
        hub: hub ? { id: hub.id, title: hub.title, surplus_lbs: hub.surplus_nourishment_lbs_monthly, staff_hours_reclaimed: hub.staff_hours_reclaimed_weekly } : nil,
        pending_batches_count: Delivery.where(crates_staged_at_ramp: false).count
      }
    end
  end
end
