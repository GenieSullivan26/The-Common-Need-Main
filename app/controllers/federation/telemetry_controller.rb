# frozen_string_literal: true

module Federation
  class TelemetryController < ApplicationController
    allow_unauthenticated_access

    def show
      authorize FederatedNode, :telemetry?
      render json: FederationTelemetryService.new.aggregate_telemetry
    end
  end
end
