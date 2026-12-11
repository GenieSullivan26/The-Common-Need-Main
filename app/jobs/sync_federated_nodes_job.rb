# frozen_string_literal: true

class SyncFederatedNodesJob < ApplicationJob
  queue_as :default

  def perform
    telemetry_service = FederationTelemetryService.new
    telemetry = telemetry_service.aggregate_telemetry
    telemetry_service.validate_no_pii!(telemetry)

    FederatedNode.find_each do |node|
      node.update!(
        last_synced_at: Time.current,
        household_pii_bytes_on_hub: 0,
        state: "healthy"
      )
    end

    telemetry
  end
end
