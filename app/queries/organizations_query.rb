# frozen_string_literal: true

class OrganizationsQuery
  TAXONOMY_CATEGORIES = CommonNeed::ORGANIZATION_TAXONOMY_CATEGORIES

  attr_reader :node_code, :category_key, :search_text, :sort

  def initialize(node_code: CommonNeed.local_node_code, category_key: "all", search_text: nil, sort: "featured")
    @node_code = node_code.to_s.strip.presence || CommonNeed.local_node_code
    @category_key = category_key.to_s.strip
    @category_key = "all" if @category_key.empty?
    @search_text = search_text.to_s.strip
    @sort = sort.to_s.strip.presence || "featured"
  end

  def call
    scope = Hub.verified_hubs
               .for_instance(node_code)
               .includes(:partner_organization, :service_items, :calendar_events, :organization_ratings)
    scope = filter_by_category(scope)
    scope = filter_by_search(scope)
    apply_sort(scope)
  end
  alias query call

  private

  def filter_by_category(scope)
    return scope if category_key == "all"
    return scope.none unless TAXONOMY_CATEGORIES.include?(category_key)

    scope.with_category(category_key)
  end

  def filter_by_search(scope)
    return scope if search_text.empty?

    pattern = "%#{ActiveRecord::Base.sanitize_sql_like(search_text.downcase)}%"
    scope.where(search_sql_clause, q: pattern)
  end

  def search_sql_clause
    <<~SQL.squish
      LOWER(title) LIKE :q
      OR LOWER(short_name) LIKE :q
      OR LOWER(COALESCE(subtitle, '')) LIKE :q
      OR LOWER(COALESCE(description, '')) LIKE :q
      OR LOWER(COALESCE(categories_summary, '')) LIKE :q
      OR LOWER(COALESCE(address, '')) LIKE :q
      OR LOWER(COALESCE(governance_model, '')) LIKE :q
      OR LOWER(array_to_string(category_keys, ' ')) LIKE :q
      OR LOWER(array_to_string(community_services, ' ')) LIKE :q
      OR EXISTS (
        SELECT 1 FROM service_items si
        WHERE si.hub_id = hubs.id
          AND (LOWER(si.title) LIKE :q OR LOWER(COALESCE(si.dietary_and_safety_tags, '')) LIKE :q)
      )
      OR EXISTS (
        SELECT 1 FROM calendar_events ce
        WHERE ce.hub_id = hubs.id
          AND (LOWER(ce.title) LIKE :q OR LOWER(COALESCE(ce.description, '')) LIKE :q OR LOWER(COALESCE(ce.keywords, '')) LIKE :q)
      )
    SQL
  end

  def apply_sort(scope)
    case sort
    when "rating"
      scope.order(member_audit_score: :desc, ratings_count: :desc, display_order: :asc)
    when "distance"
      scope.order(distance_miles: :asc, display_order: :asc)
    when "events"
      scope.order(Arel.sql("(SELECT COUNT(*) FROM calendar_events WHERE calendar_events.hub_id = hubs.id) DESC"), display_order: :asc)
    else
      scope.ordered
    end
  end
end
