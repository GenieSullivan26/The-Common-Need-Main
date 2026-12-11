# frozen_string_literal: true

module CommonNeed
  VERSION = "1.0.0"

  COMMUNITY_TAXONOMY_CATEGORIES = %w[
    food
    mutual_aid
    co_ops
    garden
    pets
    health
    medical
    mental_health
    public_safety
    legal_aid
    housing
    social_services
    public_sector
    veteran_services
    employment
    education
    youth_services
    arts
    recreation
  ].freeze

  PAPERWORK_TEMPLATES = [
    "Social Services: CalFresh / SNAP, Medi-Cal & LIHEAP Packet",
    "Legal Aid: Eviction Defense & Record Expungement Intake",
    "Housing: Emergency Rent Relief & Habitability Packet",
    "Public Sector: Municipal ID & Paratransit Fee Waiver",
    "Veteran Services: VA Disability Claim & DD-214 Support Packet"
  ].freeze

  ORGANIZING_PILLARS = {
    guides: "Launch & Governance Guides",
    coalition: "Coalition & Campaign Logistics",
    education: "Class Formation & Popular Education"
  }.freeze

  CURRICULUM_TRACKS = [
    "Mutual Aid vs. Charity & Political Economy of the Neighborhood",
    "Tenant Unions, Land Trusts & Collective Bargaining",
    "Worker Co-ops, Workplace Organizing & Solidarity Economics",
    "Participatory Democracy, Abolitionist Care & Community Safety"
  ].freeze

  DEFAULT_BATCH_CODE = "BATCH #OAK-409"
  DEFAULT_LOOP_TITLE = "Deep East Oakland → Fruitvale Loop"
  HOUSEHOLD_PII_BYTES_ON_HUB = 0

  class << self
    def local_ollama_endpoint
      @local_ollama_endpoint || ENV.fetch("LOCAL_OLLAMA_URL", "http://127.0.0.1:11434/api/generate")
    end
    attr_writer :local_ollama_endpoint

    def local_ollama_model
      @local_ollama_model || ENV.fetch("LOCAL_OLLAMA_MODEL", "llama3:local-oak-01")
    end
    attr_writer :local_ollama_model

    def local_osrm_endpoint
      @local_osrm_endpoint || ENV.fetch("LOCAL_OSRM_URL", "http://127.0.0.1:5000")
    end
    attr_writer :local_osrm_endpoint

    def local_node_code
      @local_node_code || ENV.fetch("LOCAL_NODE_CODE", "#OAK-01")
    end
    attr_writer :local_node_code

    def default_srid
      4326
    end

    def zero_means_testing?
      true
    end

    def zero_pii_enforced?
      HOUSEHOLD_PII_BYTES_ON_HUB.zero?
    end
  end
end
