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

  ORGANIZATION_EXTRA_CATEGORIES = %w[
    political_education
    advocacy
    social_justice
    labor
    faith
  ].freeze

  ORGANIZATION_TAXONOMY_CATEGORIES = (COMMUNITY_TAXONOMY_CATEGORIES + ORGANIZATION_EXTRA_CATEGORIES).freeze

  ORGANIZATION_CATEGORY_PILLS = [
    { key: "food", emoji: "🍎", label: "Food" },
    { key: "mutual_aid", emoji: "🤝", label: "Mutual Aid" },
    { key: "co_ops", emoji: "🌻", label: "Co-ops" },
    { key: "garden", emoji: "🌱", label: "Garden" },
    { key: "pets", emoji: "🐾", label: "Pets" },
    { key: "health", emoji: "😷", label: "Health" },
    { key: "medical", emoji: "🩺", label: "Medical" },
    { key: "mental_health", emoji: "🧠", label: "Mental health" },
    { key: "public_safety", emoji: "🛟", label: "Public safety" },
    { key: "legal_aid", emoji: "⚖️", label: "Legal aid" },
    { key: "housing", emoji: "🏠", label: "Housing" },
    { key: "social_services", emoji: "📋", label: "Social services" },
    { key: "public_sector", emoji: "🏛️", label: "Public sector" },
    { key: "veteran_services", emoji: "🎖️", label: "Veteran services" },
    { key: "employment", emoji: "🛠️", label: "Employment" },
    { key: "education", emoji: "📚", label: "Education" },
    { key: "youth_services", emoji: "🎒", label: "Youth services" },
    { key: "arts", emoji: "🎨", label: "Arts" },
    { key: "recreation", emoji: "⚽", label: "Recreation" },
    { key: "political_education", emoji: "📖", label: "Political education" },
    { key: "advocacy", emoji: "📣", label: "Advocacy" },
    { key: "social_justice", emoji: "✊", label: "Social justice" },
    { key: "labor", emoji: "⚒️", label: "Labor" },
    { key: "faith", emoji: "🕊️", label: "Faith" }
  ].freeze

  ORGANIZATION_RATING_TAGS = [
    "Free & No Income Check",
    "Warm & Welcoming",
    "Easy to Access",
    "Great Free Items & Help",
    "Neighbors Look Out for Each Other"
  ].freeze

  PAPERWORK_TEMPLATES = [
    "Social Services: Food Stamps (CalFresh), Medi-Cal & Utility Help",
    "Legal Aid: Eviction Help & Clearing Old Court Records",
    "Housing: Emergency Rent Help & Safe Home Repairs",
    "Public Sector: Free City ID & Discount Transit / Rides",
    "Veteran Services: VA Disability Help & DD-214 Records"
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
