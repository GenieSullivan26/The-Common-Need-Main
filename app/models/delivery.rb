# frozen_string_literal: true

class Delivery < ApplicationRecord
  include AASM

  belongs_to :care_basket, optional: true
  belongs_to :user, optional: true
  belongs_to :volunteer, class_name: "User", optional: true
  has_many :route_stops, -> { order(:stop_number) }, dependent: :destroy, inverse_of: :delivery

  validates :batch_code, presence: true, uniqueness: true
  validates :milestone_step, inclusion: { in: [1, 2, 3, 4] }

  aasm column: :state do
    state :shift_claimed
    state :hubs_loaded, initial: true
    state :next_stop
    state :delivered

    event :load_hubs do
      transitions from: %i[shift_claimed hubs_loaded], to: :hubs_loaded
      after do
        self.milestone_step = 2
        save! if persisted?
      end
    end

    event :advance_to_next_stop do
      transitions from: %i[shift_claimed hubs_loaded next_stop], to: :next_stop
      after do
        narrow_window_after_stop_2!
      end
    end

    event :complete_delivery do
      transitions from: %i[hubs_loaded next_stop delivered], to: :delivered
      after do
        self.milestone_step = 4
        self.window_headline = "Delivered ✓ (Handoff Complete)"
        save! if persisted?
      end
    end
  end

  def narrow_window_after_stop_2!
    self.window_headline = "Window: 2:38 PM – 2:45 PM (You Are Next!)"
    self.expanded_window_title = "Next Stop! Arriving 2:38 PM – 2:45 PM"
    self.expanded_stops_away = "● Volunteer Marcus just completed Stop #2 — heading to your block now!"
    self.narrowed = true
    self.milestone_step = 3
    self.state = "next_stop" if %w[hubs_loaded shift_claimed].include?(state)

    if persisted?
      save!
      stop2 = route_stops.find_by(stop_number: 2)
      if stop2 && !stop2.confirmed?
        stop2.update!(
          state: "confirmed",
          confirmed_at: Time.current,
          confirmed_badge_text: "✓ Confirmed 2:26 PM",
          scheduled_window: "2:26 PM",
          manifest_summary: "N95 masks consolidated • Window narrowed to 2:38–2:45 PM"
        )
      end
      stop3 = route_stops.find_by(stop_number: 3)
      stop3&.update!(scheduled_window: "2:38–2:45 PM")
    end

    self
  end

  def sync_handoff_from_flags!
    parts = []
    parts << "Walk up 4 porch steps" if bring_up_porch_steps?
    parts << "wait 60s" if wait_60s_at_door?
    self.handoff_instructions = parts.any? ? "Handoff: #{parts.join(' & ')}" : "Handoff: Standard door dropoff"
    save! if persisted?
    handoff_instructions
  end

  def completed_stops_count
    route_stops.where(state: %w[confirmed completed]).count
  end
end
