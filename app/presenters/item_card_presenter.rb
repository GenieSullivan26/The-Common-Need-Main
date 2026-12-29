# frozen_string_literal: true

class ItemCardPresenter
  attr_reader :item, :default_hub_label

  def initialize(item, hub_label: nil)
    @item = item
    @default_hub_label = hub_label
  end

  def category_slug
    fetch_attr(:category_key) || fetch_attr(:category, "food")
  end

  def category_chip_label
    fetch_attr(:category_chip, "🍎 FOOD")
  end

  def title
    fetch_attr(:title, "Organic Collard Greens, Kale & 25lb Staple Grain Box")
  end

  def tags_summary
    fetch_attr(:dietary_and_safety_tags) || fetch_attr(:tags_summary, "Vegan / GF / Halal • Fresh Greens + Rice, Pinto Beans & Oats")
  end

  def yield_and_stock_summary
    fetch_attr(:yield_summary, "Yield: ~39 Nourishing Family Meals (28 lbs) • High Stock")
  end

  def action_type
    raw = fetch_attr(:interaction_mode) || fetch_attr(:action_type, :add_share)
    raw.to_sym
  end

  def stepper_key
    fetch_attr(:stepper_key, "collards")
  end

  def initial_qty
    fetch_attr(:initial_qty, 1)
  end

  def button_label
    fetch_attr(:cta_label) || fetch_attr(:button_label, "+ Add Share")
  end

  def basket_item_name
    fetch_attr(:basket_item_name, title)
  end

  def basket_hub_label
    fetch_attr(:basket_hub_label, default_hub_label || "East Oakland Hub")
  end

  def hub_slug
    if item.respond_to?(:hub) && item.hub
      item.hub.slug
    else
      fetch_attr(:hub_slug, infer_hub_slug_from_label(basket_hub_label))
    end
  end

  def service_item_id
    item.respond_to?(:id) ? item.id : fetch_attr(:id)
  end

  def paperwork_template_title
    fetch_attr(:paperwork_template_name) || fetch_attr(:paperwork_template, title)
  end

  def as_json(*)
    {
      id: service_item_id,
      category: category_slug,
      category_chip: category_chip_label,
      title: title,
      tags_summary: tags_summary,
      yield_summary: yield_and_stock_summary,
      action_type: action_type.to_s,
      button_label: button_label,
      basket_item_name: basket_item_name,
      basket_hub_label: basket_hub_label,
      hub_slug: hub_slug,
      paperwork_template: paperwork_template_title
    }
  end

  private

  def infer_hub_slug_from_label(label)
    down = label.to_s.downcase
    return "west-county" if down.include?("west county") || (down.include?("sanctuary") && !down.include?("interfaith"))
    return "interfaith-sanctuary" if down.include?("interfaith") || down.include?("sacred commons")
    return "east-bay-pop-ed" if down.include?("popular education") || down.include?("pop ed") || down.include?("political study")
    return "oakland-labor-advocacy" if down.include?("tenants union") || down.include?("labor solidarity") || down.include?("rank-and-file")
    return "fruitvale" if down.include?("fruitvale")
    return "san-antonio" if down.include?("san antonio")

    "east-oakland"
  end

  def fetch_attr(key, default = nil)
    if item.respond_to?(key)
      val = item.public_send(key)
      (val.nil? || val == "") ? default : val
    elsif item.is_a?(Hash)
      val = item.key?(key) ? item[key] : item[key.to_s]
      (val.nil? || val == "") ? default : val
    else
      default
    end
  end
end
