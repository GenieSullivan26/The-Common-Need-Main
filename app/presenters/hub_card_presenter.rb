# frozen_string_literal: true

class HubCardPresenter
  attr_reader :hub

  def initialize(hub)
    @hub = hub
  end

  def badge_label
    fetch_attr(:badge_label, "NO MEANS-TESTING")
  end

  def audit_score_text
    score = if hub.respond_to?(:formatted_audit_score)
              hub.formatted_audit_score
            else
              fetch_attr(:member_audit_score, "4.9")
            end
    "★ #{score} Member Audit"
  end

  def title
    hub.respond_to?(:title_text) ? hub.title_text : fetch_attr(:title, "East Oakland Collective Pantry & Commons")
  end

  def subtitle_with_distance
    categories = fetch_attr(:categories_summary, "Food, Mutual Aid, Co-ops, Urban Garden & Pet Care")
    distance = if hub.respond_to?(:formatted_distance_miles)
                 hub.formatted_distance_miles
               else
                 fetch_attr(:distance_miles, "1.2")
               end
    "#{categories} • #{distance} mi away"
  end

  def hub_label
    fetch_attr(:short_name, title)
  end

  def items
    raw_items = if hub.respond_to?(:service_items)
                  hub.service_items
                else
                  fetch_attr(:items, [])
                end
    Array(raw_items).map { |item| ItemCardPresenter.new(item, hub_label: hub_label) }
  end

  private

  def fetch_attr(key, default = nil)
    if hub.respond_to?(key)
      val = hub.public_send(key)
      val.nil? ? default : val
    elsif hub.is_a?(Hash)
      val = hub.key?(key) ? hub[key] : hub[key.to_s]
      val.nil? ? default : val
    else
      default
    end
  end
end
