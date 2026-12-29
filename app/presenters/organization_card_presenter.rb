# frozen_string_literal: true

class OrganizationCardPresenter
  attr_reader :hub

  PILL_LOOKUP = CommonNeed::ORGANIZATION_CATEGORY_PILLS.index_by { |p| p[:key] }.freeze

  def initialize(hub)
    @hub = hub
  end

  def id = hub.id
  def slug = hub.slug
  def node_code = hub.node_code.presence || CommonNeed.local_node_code
  def title = hub.title_text
  def short_name = hub.short_name.presence || title
  def badge_label = hub.badge_label.presence || "VERIFIED COLLECTIVE"
  def ein_number = hub.ein_number.presence || hub.partner_organization&.ein_number
  def address = hub.address.presence || hub.partner_organization&.hub_address || "Oakland, CA"
  def distance_miles = hub.distance_miles.to_f
  def formatted_distance_miles = hub.formatted_distance_miles
  def audit_score = hub.member_audit_score.to_f.round(2)
  def formatted_audit_score = hub.formatted_audit_score
  def ratings_count = hub.ratings_count.to_i
  def description = hub.description.presence || hub.subtitle_text
  def governance_model = hub.governance_model.presence || "Community-Governed Collective"
  def hours_summary = hub.hours_summary.presence || "Hours posted locally on node"
  def contact_channel = hub.contact_channel.presence || "In-person desk & local node inbox"
  def languages_spoken = Array(hub.languages_spoken).presence || ["English"]
  def accessibility_features = Array(hub.accessibility_features)
  def community_services = Array(hub.community_services)
  def category_keys = Array(hub.category_keys)
  def calendar_org_slug = hub.calendar_org_slug

  def category_pills
    category_keys.map do |key|
      PILL_LOOKUP[key] || { key: key, emoji: "🏷️", label: key.tr("_", " ").capitalize }
    end
  end

  def goods_and_services
    @goods_and_services ||= hub.service_items.map { |item| ItemCardPresenter.new(item, hub_label: short_name) }
  end

  def events
    @events ||= hub.calendar_events.sort_by { |e| [e.display_order.to_i, e.id.to_i] }.map { |ev| CalendarEventPresenter.new(ev) }
  end

  def recent_ratings
    @recent_ratings ||= hub.organization_ratings.first(10).map(&:as_directory_json)
  end

  def offerings_count
    goods_and_services.size + community_services.size
  end

  def events_count
    events.size
  end

  def rating_badge_text
    count_label = ratings_count.positive? ? " (#{ratings_count})" : ""
    "★ #{formatted_audit_score}#{count_label}"
  end

  def search_haystack
    parts = [
      title, short_name, description, address, governance_model, hours_summary,
      category_keys.map { |k| k.tr("_", " ") }.join(" "),
      community_services.join(" "),
      languages_spoken.join(" "),
      goods_and_services.map { |i| "#{i.title} #{i.tags_summary}" }.join(" "),
      events.map { |e| "#{e.title} #{e.description} #{e.keywords}" }.join(" ")
    ]
    parts.join(" ").downcase
  end

  def as_json(*)
    {
      id: id,
      slug: slug,
      calendar_org_slug: calendar_org_slug,
      node_code: node_code,
      title: title,
      short_name: short_name,
      badge_label: badge_label,
      ein_number: ein_number,
      address: address,
      distance_miles: distance_miles,
      formatted_distance_miles: formatted_distance_miles,
      audit_score: audit_score,
      formatted_audit_score: formatted_audit_score,
      ratings_count: ratings_count,
      description: description,
      governance_model: governance_model,
      hours_summary: hours_summary,
      contact_channel: contact_channel,
      languages_spoken: languages_spoken,
      accessibility_features: accessibility_features,
      community_services: community_services,
      category_keys: category_keys,
      category_pills: category_pills,
      goods_and_services: goods_and_services.map(&:as_json),
      events: serialized_events,
      recent_ratings: recent_ratings,
      offerings_count: offerings_count,
      events_count: events_count
    }
  end

  private

  def serialized_events
    events.map do |ev|
      ev.as_json.merge(
        id: ev.event.id,
        rsvp_title: ev.rsvp_title,
        secondary_action_type: ev.secondary_action_type.to_s,
        secondary_label: ev.secondary_button_label,
        secondary_payload_title: ev.secondary_payload_title,
        secondary_hub_label: ev.secondary_hub_label
      )
    end
  end
end
