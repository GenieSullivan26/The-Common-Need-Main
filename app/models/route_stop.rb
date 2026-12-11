# frozen_string_literal: true

class RouteStop < ApplicationRecord
  include AASM

  belongs_to :delivery, inverse_of: :route_stops
  belongs_to :hub, optional: true

  validates :stop_number, presence: true, numericality: { greater_than_or_equal_to: 1 }
  validates :stop_type, inclusion: { in: %w[pickup dropoff] }
  validates :title, presence: true

  aasm column: :state do
    state :pending, initial: true
    state :confirmed
    state :completed

    event :confirm do
      transitions from: %i[pending confirmed], to: :confirmed
      after do
        self.confirmed_at ||= Time.current
        self.confirmed_badge_text ||= "✓ Confirmed #{confirmed_at.strftime('%-I:%M %p')}"
        save! if persisted?
        delivery&.narrow_window_after_stop_2! if stop_number == 2
      end
    end

    event :complete do
      transitions from: %i[pending confirmed completed], to: :completed
      after do
        self.confirmed_at ||= Time.current
        save! if persisted?
      end
    end
  end

  def latitude
    coordinates&.y
  end

  def longitude
    coordinates&.x
  end
end
