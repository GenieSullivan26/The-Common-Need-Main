# frozen_string_literal: true

class TimebankEntry < ApplicationRecord
  include AASM

  belongs_to :user, optional: true

  validates :shift_code, presence: true, uniqueness: true
  validates :shift_title, presence: true
  validates :hours_contributed, numericality: { greater_than: 0 }

  scope :for_loop, ->(key) { where(loop_key: key.to_s) }
  scope :claimed_shifts, -> { where(state: %w[claimed completed]) }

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

  def covers_hub_slug?(slug)
    Array(covered_hub_slugs).include?(slug.to_s)
  end

  def volunteer_display_name
    user&.name.presence || (loop_key == "fruitvale" ? "Elena R." : "Marcus Vance")
  end

  def as_mesh_payload
    {
      id: id,
      shift_code: shift_code,
      shift_title: shift_title,
      pickup_address: pickup_address,
      loop_key: loop_key,
      covered_hub_slugs: Array(covered_hub_slugs),
      households_count: households_count,
      distance_miles: distance_miles.to_f,
      volunteer_id: user_id,
      volunteer_name: volunteer_display_name,
      state: state,
      status_badge: claimed? || completed? ? "Signed Up ✓" : "+ Sign Up for Shift"
    }
  end
end
