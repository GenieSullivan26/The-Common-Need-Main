# frozen_string_literal: true

class TimebankEntry < ApplicationRecord
  include AASM

  belongs_to :user, optional: true

  validates :shift_code, presence: true, uniqueness: true
  validates :shift_title, presence: true
  validates :hours_contributed, numericality: { greater_than: 0 }

  aasm column: :state do
    state :open, initial: true
    state :claimed
    state :completed

    event :claim do
      transitions from: %i[open claimed], to: :claimed
    end

    event :complete do
      transitions from: %i[open claimed completed], to: :completed
    end
  end
end
