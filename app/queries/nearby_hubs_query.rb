# frozen_string_literal: true

class NearbyHubsQuery
  DEFAULT_OAKLAND_LAT = 37.7651
  DEFAULT_OAKLAND_LNG = -122.1755
  DEFAULT_RADIUS_METERS = 15_000

  attr_reader :latitude, :longitude, :radius_meters, :category_key, :search_text

  def initialize(latitude: DEFAULT_OAKLAND_LAT, longitude: DEFAULT_OAKLAND_LNG, radius_meters: DEFAULT_RADIUS_METERS, category_key: nil, search_text: nil)
    @latitude = latitude.to_f
    @longitude = longitude.to_f
    @radius_meters = radius_meters.to_i
    @category_key = category_key.to_s.strip
    @search_text = search_text.to_s.strip
  end

  def call
    scope = Hub.verified_hubs.includes(:service_items)
    scope = filter_by_spatial_radius(scope)
    scope = filter_by_category(scope)
    scope = filter_by_search_text(scope)
    order_by_spatial_distance(scope)
  end
  alias_method :query, :call

  def spatial_sql_clause
    "ST_DWithin(coordinates, ST_SetSRID(ST_MakePoint(#{longitude}, #{latitude}), 4326)::geography, #{radius_meters})"
  end

  def distance_sql_expression
    "ST_Distance(coordinates, ST_SetSRID(ST_MakePoint(#{longitude}, #{latitude}), 4326)::geography)"
  end

  private

  def filter_by_spatial_radius(scope)
    return scope if radius_meters <= 0

    scope.where(
      "coordinates IS NULL OR ST_DWithin(coordinates, ST_SetSRID(ST_MakePoint(:lng, :lat), 4326)::geography, :radius)",
      lng: longitude,
      lat: latitude,
      radius: radius_meters
    )
  end

  def filter_by_category(scope)
    return scope if category_key.empty? || category_key == "all"

    scope.where(":cat = ANY(category_keys)", cat: category_key)
  end

  def filter_by_search_text(scope)
    return scope if search_text.empty?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(search_text.downcase)}%"
    scope.where("LOWER(title) LIKE :q OR LOWER(COALESCE(address, '')) LIKE :q", q: pattern)
  end

  def order_by_spatial_distance(scope)
    point_sql = ActiveRecord::Base.sanitize_sql_array(
      ["ST_Distance(coordinates, ST_SetSRID(ST_MakePoint(?, ?), 4326)::geography) ASC NULLS LAST", longitude, latitude]
    )
    scope.order(Arel.sql(point_sql))
  end
end
