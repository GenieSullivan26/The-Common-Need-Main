# frozen_string_literal: true

class CareBasketItem < ApplicationRecord
  belongs_to :care_basket, inverse_of: :care_basket_items
  belongs_to :service_item, optional: true

  validates :item_name, presence: true
  validates :quantity, numericality: { greater_than_or_equal_to: 1 }

  after_save :sync_basket_ledger!
  after_destroy :sync_basket_ledger!

  private

  def sync_basket_ledger!
    care_basket&.recalculate_ledger!
  end
end
