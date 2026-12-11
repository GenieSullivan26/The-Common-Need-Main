# frozen_string_literal: true

class ServiceItem < ApplicationRecord
  include AASM

  belongs_to :hub, inverse_of: :service_items
  belongs_to :created_by, class_name: "User", optional: true
  has_many :care_basket_items, dependent: :nullify

  validates :category_key,
            presence: true,
            inclusion: { in: CommonNeed::COMMUNITY_TAXONOMY_CATEGORIES }
  validates :title, presence: true
  validates :stock_quantity, numericality: { greater_than_or_equal_to: 0 }

  scope :ordered, -> { order(:display_order, :id) }
  scope :by_category, lambda { |category|
    if category.present? && category.to_s != "all"
      where(category_key: category.to_s)
    else
      all
    end
  }
  scope :matching_query, lambda { |query|
    if query.present?
      q = "%#{sanitize_sql_like(query.to_s.strip)}%"
      where(
        "title ILIKE :q OR dietary_and_safety_tags ILIKE :q OR yield_summary ILIKE :q OR category_key ILIKE :q",
        q: q
      )
    else
      all
    end
  }
  scope :in_stock, -> { where(state: %w[available low_stock]).where("stock_quantity > 0") }
  scope :live_surplus_only, -> { where(live_surplus: true) }

  aasm column: :state do
    state :available, initial: true
    state :low_stock
    state :depleted

    event :mark_low_stock do
      transitions from: %i[available depleted], to: :low_stock
    end

    event :deplete_stock do
      transitions from: %i[available low_stock], to: :depleted
    end

    event :restock do
      transitions from: %i[low_stock depleted available], to: :available
    end
  end

  def paperwork_mode?
    interaction_mode == "ai_paperwork"
  end

  def stepper_mode?
    interaction_mode == "stepper"
  end

  def latitude
    pickup_coordinates&.y || hub&.latitude
  end

  def longitude
    pickup_coordinates&.x || hub&.longitude
  end
end
