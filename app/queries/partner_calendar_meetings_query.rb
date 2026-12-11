# frozen_string_literal: true

class PartnerCalendarMeetingsQuery
  SUPPORTED_DATES = [
    "Tue Nov 3",
    "Thu Nov 5",
    "Sat Nov 7",
    "Sun Nov 8"
  ].freeze

  attr_reader :day, :org_slug, :topic, :keyword, :bounding_box

  def initialize(day: "all", org_slug: "all", topic: "all", keyword: nil, bounding_box: nil)
    @day = day.to_s.strip
    @day = "all" if @day.empty?
    @org_slug = org_slug.to_s.strip
    @org_slug = "all" if @org_slug.empty?
    @topic = topic.to_s.strip
    @topic = "all" if @topic.empty?
    @keyword = keyword.to_s.strip.downcase
    @bounding_box = bounding_box
  end

  def call
    scope = CalendarEvent.ordered
    scope = scope.where(day_label: day) unless day == "all"
    scope = scope.where(org_slug: org_slug) unless org_slug == "all"
    scope = scope.where(topic_key: topic) unless topic == "all"
    scope = filter_by_keyword(scope) unless keyword.empty?
    scope = filter_by_bounds(scope) if bounding_box.is_a?(Hash)
    scope
  end
  alias_method :query, :call

  private

  def filter_by_keyword(scope)
    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(keyword)}%"
    scope.where(
      "LOWER(title) LIKE :q OR LOWER(host_sub) LIKE :q OR LOWER(category_chip) LIKE :q OR LOWER(location) LIKE :q OR LOWER(COALESCE(keywords, '')) LIKE :q",
      q: pattern
    )
  end

  def filter_by_bounds(scope)
    min_lat = (bounding_box[:min_lat] || -90.0).to_f
    max_lat = (bounding_box[:max_lat] || 90.0).to_f
    min_lng = (bounding_box[:min_lng] || -180.0).to_f
    max_lng = (bounding_box[:max_lng] || 180.0).to_f

    scope.where(
      "coordinates IS NULL OR ST_Within(coordinates::geometry, ST_MakeEnvelope(:min_lng, :min_lat, :max_lng, :max_lat, 4326))",
      min_lng: min_lng,
      min_lat: min_lat,
      max_lng: max_lng,
      max_lat: max_lat
    )
  end
end
