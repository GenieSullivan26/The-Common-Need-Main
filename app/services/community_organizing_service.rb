# frozen_string_literal: true

require "securerandom"

class CommunityOrganizingService
  LAUNCH_PLAYBOOK_STEPS = [
    { step: 1, title: "Convene 5–12 Founding Neighbors & Map Immediate Needs", category: "Listening & Mapping" },
    { step: 2, title: "Adopt a Zero-Means-Testing Democratic Charter (1 Member = 1 Vote)", category: "Governance" },
    { step: 3, title: "Secure a Neighborhood Staging Hub & Cold-Chain / Shelter Partners", category: "Infrastructure" },
    { step: 4, title: "Establish Rotating Facilitation, Recallable Stewards & Conflict Care", category: "Accountability" },
    { step: 5, title: "Launch Weekly Solidarity Distributions & Volunteer Courier Loops", category: "Logistics" },
    { step: 6, title: "Peer Your Local Node to the Regional Federation (0 Bytes PII Exposed)", category: "Federation" }
  ].freeze

  POPULAR_EDUCATION_TRACKS = [
    {
      id: "mutual-aid-vs-charity",
      title: "Mutual Aid vs. Charity & Political Economy of the Neighborhood",
      duration: "90 min study circle"
    },
    {
      id: "tenant-unions-land-trusts",
      title: "Tenant Unions, Land Trusts & Collective Bargaining",
      duration: "2 hr workshop"
    },
    {
      id: "worker-coops-solidarity-econ",
      title: "Worker Co-ops, Workplace Organizing & Solidarity Economics",
      duration: "2 hr workshop"
    },
    {
      id: "participatory-democracy-care",
      title: "Participatory Democracy, Abolitionist Care & Community Safety",
      duration: "90 min assembly"
    }
  ].freeze

  LEADERSHIP_PIPELINE_STAGES = [
    "Neighbor / Care Recipient",
    "Regular Shift Co-Host",
    "Block Captain / Hub Steward",
    "Federated Assembly Delegate"
  ].freeze

  def initialize(node_code: CommonNeed.local_node_code)
    @node_code = node_code.to_s
  end

  def overview_bundle
    {
      node_code: @node_code,
      pillars: CommonNeed::ORGANIZING_PILLARS,
      launch_playbook_steps: LAUNCH_PLAYBOOK_STEPS,
      popular_education_tracks: POPULAR_EDUCATION_TRACKS,
      leadership_pipeline_stages: LEADERSHIP_PIPELINE_STAGES,
      household_pii_bytes_exposed: 0
    }
  end

  def build_charter_packet(collective_name:, collective_type: "Mutual Aid Collective", decision_model: "Modified Consensus + 1 Member = 1 Vote")
    clean_name = collective_name.to_s.strip
    clean_name = "East Oakland Solidarity Collective" if clean_name.empty?
    {
      collective_name: clean_name,
      collective_type: collective_type,
      decision_model: decision_model,
      node_code: @node_code,
      zero_means_testing: true,
      charter_markdown: <<~CHARTER
        # #{clean_name} — Founding Solidarity Charter
        - **Type:** #{collective_type}
        - **Local Node:** #{@node_code}
        - **Decision Model:** #{decision_model}
        - **Access Guarantee:** Unconditional Solidarity (Zero Means-Testing, $0 Cost)
        - **Privacy Guarantee:** 0 Bytes of Household PII shared outside the sovereign local node.
      CHARTER
    }
  end

  def schedule_popular_ed_cohort(title:, session_type: "Study Circle", day: "Sat Nov 7", location: "7800 MacArthur Blvd", sync_to_member_calendar: true, published_by: nil)
    clean_title = title.to_s.strip
    clean_title = "Neighborhood Study Circle & Skill-Share" if clean_title.empty?

    created_event = nil
    if sync_to_member_calendar && defined?(CalendarEvent) && CalendarEvent.respond_to?(:create!)
      created_event = CalendarEvent.create!(
        day_label: day,
        date_time_badge: "#{day} • 2:00 PM – 4:00 PM",
        org_slug: "east_oakland",
        topic_key: "youth",
        category_chip: "📚 EDUCATION • ✊ ORGANIZING",
        title: "#{session_type}: #{clean_title}",
        host_sub: "Hosted by: Partner Organizing Hub • 📍 #{location}",
        location: location,
        description: "Popular education & solidarity cohort hosted on #{@node_code}. Zero means-testing.",
        accessibility_badge: "✓ Childcare Space • ✓ Bilingual Facilitation",
        keywords: "organizing education study circle #{clean_title.downcase}",
        rsvp_label: "+ RSVP on Local Node",
        rsvp_title: clean_title,
        secondary_action_type: "delivery_box",
        secondary_label: "🚚 Request Study Reader Packet",
        secondary_payload_title: "#{clean_title} Printed Reader Kit",
        secondary_hub_label: "Organizing Hub • #{@node_code}",
        published_by: published_by
      )
    end

    {
      cohort_id: "cohort-#{SecureRandom.hex(4)}",
      calendar_event_id: created_event&.id,
      title: clean_title,
      session_type: session_type,
      day: day,
      location: location,
      node_code: @node_code,
      synced_to_member_calendar: !!sync_to_member_calendar,
      zero_means_testing: true
    }
  end
end
