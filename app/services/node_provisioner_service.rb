# frozen_string_literal: true

require "securerandom"

class NodeProvisionerService
  attr_reader :name, :domain, :deployment_mode, :osrm_region, :node_code

  def initialize(name:, domain:, deployment_mode: "Standalone Sovereign Docker", osrm_region: "Bay Area / NorCal OSRM", node_code: nil)
    @name = name
    @domain = domain
    @deployment_mode = deployment_mode
    @osrm_region = osrm_region
    @node_code = (node_code && !node_code.to_s.strip.empty?) ? node_code : generate_node_code
  end

  def provision!
    peer_token = "peer-#{node_code.downcase.delete('#')}-#{SecureRandom.hex(6)}"
    {
      node_code: node_code,
      name: name,
      domain: domain,
      deployment_mode: deployment_mode,
      osrm_region: osrm_region,
      federation_peer_token: peer_token,
      household_pii_bytes_on_hub: 0,
      stack_version: "Rails 8.0 + PostGIS 3.4 + Solid Stack + OSRM 5.27 + Photon (Zero Redis)",
      docker_compose_yaml: generate_docker_compose(peer_token),
      state: "healthy"
    }
  end

  def generate_docker_compose(peer_token = "peer-local")
    <<~YAML
      services:
        common_need_web:
          image: ghcr.io/geniesullivan26/the-common-need-main:latest
          environment:
            RAILS_ENV: "production"
            SOLID_QUEUE_IN_PUMA: "true"
            LOCAL_NODE_CODE: "#{node_code}"
            NODE_NAME: "#{name}"
            APP_HOST: "#{domain}"
            DEPLOYMENT_MODE: "#{deployment_mode}"
            LOCAL_OSRM_URL: "http://osrm_router:5000"
            PHOTON_GEOCODER_URL: "http://photon_geocoder:2322"
            LOCAL_OLLAMA_URL: "http://127.0.0.1:11434/api/generate"
            FEDERATION_PEER_TOKEN: "#{peer_token}"
            HOUSEHOLD_PII_BYTES_ON_HUB: "0"
          depends_on:
            - postgis_db
            - osrm_router
            - photon_geocoder
        postgis_db:
          image: postgis/postgis:17-3.4
          environment:
            POSTGRES_DB: the_common_need_production
        osrm_router:
          image: ghcr.io/project-osrm/osrm-backend:latest
          environment:
            OSRM_REGION: "#{osrm_region}"
        photon_geocoder:
          image: rtuszik/photon-docker:latest
          environment:
            REGION: "#{osrm_region}"
    YAML
  end

  private

  def generate_node_code
    prefix = name.to_s.gsub(/[^A-Za-z]/, "").upcase[0, 3]
    prefix = "NOD" if prefix.nil? || prefix.empty?
    "##{prefix}-#{rand(10..99)}"
  end
end
