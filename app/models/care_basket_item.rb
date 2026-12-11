# frozen_string_literal: true

class CareBasketItem < ApplicationRecord
  belongs_to :care_basket, inverse_of: :care_basket_items
  belongs_to :service_item, optional: true
  belongs_to :hub, optional: true
  belongs_to :partner_organization, optional: true

  validates :item_name, presence: true
  validates :quantity, numericality: { greater_than_or_equal_to: 1 }

  before_validation :resolve_hub_and_partner!
  after_save :sync_basket_ledger!
  after_destroy :sync_basket_ledger!

  private

  def resolve_hub_and_partner!
    if service_item&.hub
      self.hub ||= service_item.hub
    elsif hub.nil? && hub_slug.present?
      self.hub = Hub.find_by(slug: hub_slug.to_s)
    elsif hub.nil? && hub_label.present?
      self.hub = infer_hub_from_label(hub_label)
    elsif hub.nil?
      matched_service = ServiceItem.find_by(title: item_name) || ServiceItem.find_by(basket_item_name: item_name)
      self.service_item ||= matched_service
      self.hub = matched_service&.hub
    end

    self.hub_slug ||= hub&.slug
    self.partner_organization ||= hub&.partner_organization
    if service_item
      self.meals_count = service_item.meals_count if meals_count.to_i.zero?
      self.weight_lbs = service_item.weight_lbs if weight_lbs.to_f.zero?
      self.protective_gear_count = service_item.protective_gear_count if protective_gear_count.to_i.zero?
    end
  end

  def infer_hub_from_label(label)
    down = label.to_s.downcase
    slug = if down.include?("west county") || down.include?("sanctuary")
             "west-county"
           elsif down.include?("fruitvale senior")
             "fruitvale-senior-lunch"
           elsif down.include?("fruitvale")
             "fruitvale"
           elsif down.include?("san antonio")
             "san-antonio"
           elsif down.include?("east oakland") || down.include?("arroyo viejo")
             "east-oakland"
           end
    slug ? Hub.find_by(slug: slug) : nil
  end

  def sync_basket_ledger!
    care_basket&.recalculate_ledger!
  end
end
