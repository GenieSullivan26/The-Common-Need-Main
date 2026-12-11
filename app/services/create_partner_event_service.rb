# frozen_string_literal: true

class CreatePartnerEventService
  Result = Struct.new(:success?, :calendar_event, :error, keyword_init: true)

  def initialize(user:, hub: nil, params: {})
    @user = user
    @hub = hub
    @params = params.respond_to?(:to_h) ? params.to_h : {}
  end

  def call
    title = @params[:title].to_s.strip
    return Result.new(success?: false, error: "Event title is required") if title.empty?

    day = @params[:day_label].to_s.strip
    day = @params[:day].to_s.strip if day.empty?
    day = "Thu Nov 5" if day.empty?

    time_label = @params[:time_label].to_s.strip
    time_label = "5:00 PM – 7:30 PM" if time_label.empty?

    location = @params[:location].to_s.strip
    location = @hub&.address || "7800 MacArthur Blvd" if location.empty?

    category_chip = @params[:category_chip].to_s.strip
    category_chip = "🤝 MUTUAL AID • 🍎 FOOD" if category_chip.empty?

    event = CalendarEvent.create!(
      hub: @hub,
      published_by: @user,
      day_label: day,
      date_time_badge: "#{day} • #{time_label}",
      org_slug: @params[:org_slug].to_s.strip.presence || "east_oakland",
      topic_key: @params[:topic_key].to_s.strip.presence || "food",
      category_chip: category_chip,
      title: title,
      host_sub: "Hosted by: #{@hub&.title_text || 'East Oakland Collective Pantry'} • 📍 #{location}",
      location: location,
      description: @params[:description].to_s.strip.presence || "Community gathering published by verified local partner hub.",
      accessibility_badge: @params[:accessibility_badge].to_s.strip.presence || "✓ Childcare Space • ✓ ADA Ramp • Open to All",
      keywords: "#{title} #{category_chip} #{location}".downcase,
      rsvp_label: "+ RSVP on Local Node",
      rsvp_title: title,
      secondary_action_type: "delivery_box",
      secondary_label: "🚚 Request Event Box Delivery",
      secondary_payload_title: "#{title} Home Delivery Kit",
      secondary_hub_label: "Calendar Event • #{@hub&.short_name || 'East Oakland Hub'}",
      available_slots: (@params[:available_slots] || 50).to_i,
      coordinates: ApplicationRecord.point_from_lat_lng(
        @params[:latitude] || @hub&.latitude || 37.7651,
        @params[:longitude] || @hub&.longitude || -122.1755
      )
    )

    Result.new(success?: true, calendar_event: event)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end
end
