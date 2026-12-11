# frozen_string_literal: true

class CalendarEventPresenter
  attr_reader :event

  def initialize(event)
    @event = event
  end

  def day_label
    fetch_attr(:day_label) || fetch_attr(:day, "Tue Nov 3")
  end

  def org_slug
    fetch_attr(:org_slug) || fetch_attr(:org, "east_oakland")
  end

  def topic_slug
    fetch_attr(:topic_key) || fetch_attr(:topic, "food")
  end

  def latitude
    if event.respond_to?(:latitude) && event.latitude
      event.latitude.to_s
    else
      fetch_attr(:lat, "37.7651").to_s
    end
  end

  def longitude
    if event.respond_to?(:longitude) && event.longitude
      event.longitude.to_s
    else
      fetch_attr(:lng, "-122.1755").to_s
    end
  end

  def location
    fetch_attr(:location, "7800 MacArthur Blvd")
  end

  def keywords
    fetch_attr(:keywords, "")
  end

  def category_chip
    fetch_attr(:category_chip, "🍎 FOOD & 🌱 GARDEN")
  end

  def date_time_badge
    fetch_attr(:date_time_badge, "Tue Nov 3 • 4:00 PM – 7:00 PM")
  end

  def title
    fetch_attr(:title, "Community Harvest Dinner & Winter Seed/Compost Swap")
  end

  def host_sub
    fetch_attr(:host_sub, "Hosted by: East Oakland Collective Pantry • 📍 7800 MacArthur Blvd (1.2 mi)")
  end

  def description
    fetch_attr(:description, "")
  end

  def accessibility_badge
    fetch_attr(:accessibility_badge, "✓ Childcare Space • ✓ ADA Ramp")
  end

  def rsvp_button_label
    fetch_attr(:rsvp_label, "+ RSVP on Local Node")
  end

  def rsvp_title
    fetch_attr(:rsvp_title, title)
  end

  def secondary_action_type
    fetch_attr(:secondary_action_type, :delivery_box).to_sym
  end

  def secondary_button_label
    fetch_attr(:secondary_label, "🚚 Request Event Box Delivery")
  end

  def secondary_payload_title
    fetch_attr(:secondary_payload_title, title)
  end

  def secondary_hub_label
    fetch_attr(:secondary_hub_label, "Calendar Event • East Oakland Hub")
  end

  def as_json(*)
    {
      day: day_label,
      org: org_slug,
      topic: topic_slug,
      lat: latitude,
      lng: longitude,
      location: location,
      keywords: keywords,
      category_chip: category_chip,
      date_time_badge: date_time_badge,
      title: title,
      host_sub: host_sub,
      description: description,
      accessibility_badge: accessibility_badge
    }
  end

  private

  def fetch_attr(key, default = nil)
    if event.respond_to?(key)
      val = event.public_send(key)
      (val.nil? || val == "") ? default : val
    elsif event.is_a?(Hash)
      val = event.key?(key) ? event[key] : event[key.to_s]
      (val.nil? || val == "") ? default : val
    else
      default
    end
  end
end
