# frozen_string_literal: true

begin
  require "rgeo"
rescue LoadError
  # Allow offline syntax/unit verification when native RGeo gem is not installed
end

class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  WGS84_FACTORY = if defined?(RGeo::Geographic)
                    RGeo::Geographic.spherical_factory(srid: 4326)
                  end

  def self.point_from_lat_lng(lat, lng)
    return nil if lat.nil? || lng.nil?

    if WGS84_FACTORY
      WGS84_FACTORY.point(lng.to_f, lat.to_f)
    else
      Struct.new(:x, :y, :srid).new(lng.to_f, lat.to_f, 4326)
    end
  end

  def point_from_lat_lng(lat, lng)
    self.class.point_from_lat_lng(lat, lng)
  end
end
