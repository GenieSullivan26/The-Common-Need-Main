# frozen_string_literal: true

class PeerFederatedNodeService
  Result = Struct.new(:success?, :federated_node, :provision_bundle, :error, keyword_init: true)

  def initialize(params: {})
    @params = params.respond_to?(:to_h) ? params.to_h : {}
  end

  def call
    pii_bytes = (@params[:household_pii_bytes_on_hub] || 0).to_i
    if pii_bytes != 0
      return Result.new(success?: false, error: "household_pii_bytes_on_hub must equal 0 bytes to preserve sovereign local node privacy")
    end

    name = @params[:name].to_s.strip
    domain = @params[:domain].to_s.strip
    return Result.new(success?: false, error: "Name and domain are required") if name.empty? || domain.empty?

    provision_bundle = NodeProvisionerService.new(
      name: name,
      domain: domain,
      deployment_mode: @params[:deployment_mode].to_s.strip.empty? ? "Standalone Sovereign Docker" : @params[:deployment_mode],
      osrm_region: @params[:osrm_region].to_s.strip.empty? ? "Bay Area / NorCal OSRM" : @params[:osrm_region],
      node_code: @params[:node_code]
    ).provision!

    node = FederatedNode.create!(
      node_code: provision_bundle[:node_code],
      name: provision_bundle[:name],
      domain: provision_bundle[:domain],
      deployment_mode: provision_bundle[:deployment_mode],
      osrm_region: provision_bundle[:osrm_region],
      federation_peer_token: provision_bundle[:federation_peer_token],
      household_pii_bytes_on_hub: 0,
      last_synced_at: Time.current,
      state: "healthy"
    )

    SyncFederatedNodesJob.perform_later if defined?(SyncFederatedNodesJob)
    Result.new(success?: true, federated_node: node, provision_bundle: provision_bundle)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end
end
