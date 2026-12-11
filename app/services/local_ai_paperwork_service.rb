# frozen_string_literal: true

require "openssl"
require "base64"
require "uri"
require "json"

class LocalAiPaperworkService
  ALLOWED_LOCAL_HOSTS = %w[127.0.0.1 localhost ::1 ollama].freeze

  attr_reader :endpoint, :model_name, :node_code

  def initialize(
    endpoint: CommonNeed.local_ollama_endpoint,
    model_name: CommonNeed.local_ollama_model,
    node_code: CommonNeed.local_node_code
  )
    @endpoint = endpoint.to_s
    @model_name = model_name.to_s
    @node_code = node_code.to_s
    validate_local_endpoint!
  end

  def validate_local_endpoint!
    uri = URI.parse(endpoint)
    unless uri.is_a?(URI::HTTP) && ALLOWED_LOCAL_HOSTS.include?(uri.host.to_s.downcase)
      raise SecurityError, "Local-only AI policy violation: external cloud endpoint '#{endpoint}' is strictly prohibited (0 external bytes)."
    end

    true
  rescue URI::InvalidURIError
    raise SecurityError, "Invalid local Ollama endpoint '#{endpoint}'"
  end

  def match_prompt(prompt)
    lower = prompt.to_s.downcase
    if lower.match?(/veteran|va |dd-214|calfresh|snap|social/)
      veterans_and_social_services_match
    elsif lower.match?(/legal|eviction|housing|rent|public sector|city id|paratransit/)
      legal_housing_and_public_sector_match
    elsif lower.match?(/medical|mental|health|walker|narcan|youth|art|education|laptop|employment/)
      health_youth_and_education_match
    else
      food_garden_pet_and_coop_match
    end
  end

  def generate_encrypted_packet(template_name:, household_size: 3, preferred_language: "English / Español", situation_summary: "", delivery_mode: "download", care_basket: nil)
    validate_local_endpoint!

    plaintext_payload = JSON.generate(
      template: template_name,
      household_size: household_size.to_i,
      preferred_language: preferred_language,
      situation_summary: situation_summary,
      node_code: node_code,
      generated_at: Time.now.utc.iso8601,
      zero_means_testing: true
    )

    cipher = OpenSSL::Cipher.new("aes-256-gcm")
    cipher.encrypt
    key = cipher.random_key
    iv = cipher.random_iv
    ciphertext = cipher.update(plaintext_payload) + cipher.final
    auth_tag = cipher.auth_tag

    attached_basket_item = nil
    if delivery_mode.to_s == "courier" && care_basket
      attached_basket_item = care_basket.care_basket_items.create!(
        item_name: "Courier Printed Packet: #{template_name}",
        hub_label: "Fruitvale Legal & Civic Hub",
        badge_summary: "Encrypted Paperwork Packet",
        quantity: 1,
        weight_lbs: 0.5
      )
    end

    {
      encryption_cipher: "AES-256-GCM",
      ephemeral_key_fingerprint: OpenSSL::Digest::SHA256.hexdigest(key)[0, 16],
      iv_base64: Base64.strict_encode64(iv),
      auth_tag_base64: Base64.strict_encode64(auth_tag),
      encrypted_pdf_base64: Base64.strict_encode64(ciphertext),
      external_bytes_sent: 0,
      delivery_mode: delivery_mode.to_s,
      node_code: node_code,
      attached_basket_item: attached_basket_item
    }
  end

  private

  def veterans_and_social_services_match
    {
      node_code: node_code,
      matched_categories: %w[veteran_services social_services food],
      recommended_bundle_title: "Veterans VA Claim, CalFresh & Nourishment Bundle",
      hub_label: "Fruitvale Hub",
      reply_summary: "Matched across Veteran Services, Social Services & Food: VA Disability Claim & DD-214 Support Packet, 3-Day Expedited CalFresh / Medi-Cal / LIHEAP Filing, and Pantry Care Tote.",
      cta_label: "🧭 Start VA & CalFresh Packet"
    }
  end

  def legal_housing_and_public_sector_match
    {
      node_code: node_code,
      matched_categories: %w[legal_aid housing public_sector],
      recommended_bundle_title: "Eviction Defense, Rent Relief & Municipal ID Packet",
      hub_label: "Fruitvale Hub",
      reply_summary: "Matched across Legal Aid, Housing & Public Sector: Unlawful Detainer Answer (UD-105), Emergency Rent Relief Grant, and No-Cost Municipal City ID / Paratransit Enrollment.",
      cta_label: "🧭 Start Housing & Legal Packet"
    }
  end

  def health_youth_and_education_match
    {
      node_code: node_code,
      matched_categories: %w[health medical mental_health youth_services education employment arts],
      recommended_bundle_title: "Health Sanctuary, Medical Equipment & Youth/Worker Care Bundle",
      hub_label: "West County Hub & San Antonio Center",
      reply_summary: "Matched across Health, Medical, Mental Health, Youth, Education & Employment: N95 Respirators, ADA Mobility Walker, Bilingual Peer Counseling, Youth STEM Pack & Refurbished Linux Laptop.",
      cta_label: "+ Add Matched Care Bundle"
    }
  end

  def food_garden_pet_and_coop_match
    {
      node_code: node_code,
      matched_categories: %w[food garden pets co_ops mutual_aid],
      recommended_bundle_title: "Food, Garden, Pet & Co-op Solidarity Bundle",
      hub_label: "East Oakland Commons",
      reply_summary: "Matched across Food, Garden, Pets, Co-ops & Mutual Aid: Organic Collard Greens & 25lb Grain Box, Urban Garden Seed/Starts & 20lb Pet Kibble, Worker Co-op Sourdough & Mutual Aid Solar Lantern Kit.",
      cta_label: "+ Add Matched Items to Care Basket"
    }
  end
end
