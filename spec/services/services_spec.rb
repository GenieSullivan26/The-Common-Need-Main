# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Domain Queries & Services" do
  describe NearbyHubsQuery do
    it "builds PostGIS SRID 4326 ST_DWithin and ST_Distance clauses" do
      query = described_class.new(latitude: 37.7651, longitude: -122.1755, radius_meters: 10_000)
      expect(query.spatial_sql_clause).to include("ST_DWithin")
      expect(query.spatial_sql_clause).to include("4326")
      expect(query.distance_sql_expression).to include("ST_Distance")
    end
  end

  describe LocalAiPaperworkService do
    it "permits local Ollama endpoint and raises SecurityError on external cloud endpoints" do
      expect { described_class.new(endpoint: "http://127.0.0.1:11434/api/generate") }.not_to raise_error
      expect { described_class.new(endpoint: "https://api.openai.com/v1/chat/completions") }.to raise_error(SecurityError)
    end

    it "generates AES-256-GCM ephemeral encrypted PDF packet with 0 external bytes sent" do
      packet = described_class.new.generate_encrypted_packet(
        template_name: "Social Services: CalFresh / SNAP, Medi-Cal & LIHEAP Packet",
        household_size: 4
      )
      expect(packet[:encryption_cipher]).to eq("AES-256-GCM")
      expect(packet[:external_bytes_sent]).to eq(0)
      expect(packet[:encrypted_pdf_base64]).to be_present
    end
  end

  describe FederationTelemetryService do
    it "returns zero-knowledge aggregate telemetry with 0 PII bytes and raises SecurityError on PII keys" do
      service = described_class.new
      telemetry = service.aggregate_telemetry
      expect(telemetry[:household_pii_bytes]).to eq(0)
      expect(telemetry[:zero_knowledge_verified]).to be(true)

      expect { service.validate_no_pii!({ address: "1420 62nd Ave" }) }.to raise_error(SecurityError)
      expect(service.strip_pii({ node_code: "#OAK-01", email: "rosa@oakland-node.org" })).to eq({ node_code: "#OAK-01" })
    end
  end

  describe OsrmRoutingService do
    it "computes offline fallback route and narrows window after Stop #2 confirmation" do
      service = described_class.new
      route = service.compute_route
      expect(route[:maneuvers].size).to eq(4)

      recalc = service.recalculate_after_stop_confirmation(stop_number: 2)
      expect(recalc[:narrowed_window]).to eq("2:38–2:45 PM")
      expect(recalc[:milestone_step]).to eq(3)
    end
  end

  describe NodeProvisionerService do
    it "generates zero-Redis Rails 8 + PostGIS + OSRM sovereign Docker Compose bundle" do
      bundle = described_class.new(name: "Richmond Collective", domain: "richmond.commonneed.org").provision!
      expect(bundle[:household_pii_bytes_on_hub]).to eq(0)
      expect(bundle[:docker_compose_yaml]).to include("postgis/postgis")
      expect(bundle[:docker_compose_yaml]).to include("SOLID_QUEUE_IN_PUMA")
      expect(bundle[:docker_compose_yaml]).not_to include("redis")
      expect(bundle[:docker_compose_yaml]).not_to include("decidim")
    end
  end

  describe CommunityOrganizingService do
    it "provides 6 launch playbook steps, 4 popular education tracks, and democratic charter packets" do
      service = described_class.new
      overview = service.overview_bundle
      expect(overview[:launch_playbook_steps].size).to eq(6)
      expect(overview[:popular_education_tracks].size).to eq(4)
      expect(overview[:household_pii_bytes_exposed]).to eq(0)

      charter = service.build_charter_packet(collective_name: "Fruitvale Care Pod")
      expect(charter[:charter_markdown]).to include("Zero Means-Testing")
    end
  end

  describe ResourceNavigatorService do
    it "exposes the canonical KIN_SYSTEM_PROMPT and returns it from #call" do
      prompt = described_class::KIN_SYSTEM_PROMPT
      expect(prompt).to include("the member-only community guide for the Common Need Navigator PWA")
      expect(prompt).to include("reliable, warm neighbor on the block")
      expect(prompt).to include("Want me to go ahead and do this?")

      result = described_class.new.call(prompt: "food")
      expect(result[:system_prompt]).to eq(prompt)
    end
  end
end
