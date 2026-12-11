# frozen_string_literal: true

module Federation
  class FederatedNodesController < ApplicationController
    def index
      authorize FederatedNode, :index?
      render json: { nodes: FederatedNode.order(:id).map(&:zero_knowledge_telemetry_payload) }
    end

    def create
      authorize FederatedNode, :create?
      result = PeerFederatedNodeService.new(
        params: params.permit(:name, :domain, :deployment_mode, :osrm_region, :node_code, :household_pii_bytes_on_hub)
      ).call

      if result.success?
        render json: {
          status: "peered",
          node: result.federated_node.zero_knowledge_telemetry_payload,
          docker_compose_yaml: result.provision_bundle[:docker_compose_yaml]
        }, status: :created
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end
  end
end
