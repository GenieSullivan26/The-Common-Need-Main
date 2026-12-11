# frozen_string_literal: true

class CatalogItemsQuery
  TAXONOMY_CATEGORIES = CommonNeed::COMMUNITY_TAXONOMY_CATEGORIES

  attr_reader :category_key, :search_text, :hub_id

  def initialize(category_key: "all", search_text: nil, hub_id: nil)
    @category_key = category_key.to_s.strip
    @category_key = "all" if @category_key.empty?
    @search_text = search_text.to_s.strip
    @hub_id = hub_id
  end

  def call
    scope = ServiceItem.ordered.includes(:hub)
    scope = scope.where(hub_id: hub_id) if hub_id
    scope = filter_by_taxonomy(scope)
    filter_by_search(scope)
  end
  alias_method :query, :call

  def cached_items
    return call.to_a unless defined?(Rails) && Rails.respond_to?(:cache) && Rails.cache

    cache_key = ["catalog_items", category_key, search_text.downcase, hub_id, ServiceItem.maximum(:updated_at)&.to_i]
    Rails.cache.fetch(cache_key, expires_in: 5.minutes) { call.to_a }
  end

  def valid_taxonomy_category?
    category_key == "all" || TAXONOMY_CATEGORIES.include?(category_key)
  end

  private

  def filter_by_taxonomy(scope)
    return scope if category_key == "all"
    return scope.none unless TAXONOMY_CATEGORIES.include?(category_key)

    scope.where(category_key: category_key)
  end

  def filter_by_search(scope)
    return scope if search_text.empty?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(search_text.downcase)}%"
    scope.where(
      "LOWER(title) LIKE :q OR LOWER(COALESCE(dietary_and_safety_tags, '')) LIKE :q OR LOWER(category_key) LIKE :q",
      q: pattern
    )
  end
end
