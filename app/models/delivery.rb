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
    state :awaiting_partner_staging
    state :shift_claimed
    state :ready_for_pickup
    state :hubs_loaded, initial: true
    state :next_stop
    state :delivered

    event :mark_ready_for_pickup do
      transitions from: %i[awaiting_partner_staging shift_claimed ready_for_pickup hubs_loaded], to: :ready_for_pickup
      after do
        self.crates_staged_at_ramp = true
        self.volunteer_dispatched_at ||= Time.current
        self.milestone_step = [milestone_step.to_i, 2].max
        save! if persisted?
      end
    end

    event :load_hubs do
      transitions from: %i[awaiting_partner_staging shift_claimed ready_for_pickup hubs_loaded], to: :hubs_loaded
      after do
        self.crates_staged_at_ramp = true
        self.volunteer_dispatched_at ||= Time.current
        self.milestone_step = [milestone_step.to_i, 2].max
        save! if persisted?
      end
    end

    event :advance_to_next_stop do
      transitions from: %i[awaiting_partner_staging shift_claimed ready_for_pickup hubs_loaded next_stop], to: :next_stop
      after do
        narrow_window_after_stop_2!
      end
    end

    event :complete_delivery do
      transitions from: %i[awaiting_partner_staging shift_claimed ready_for_pickup hubs_loaded next_stop delivered], to: :delivered
      after do
        self.milestone_step = 4
        self.window_headline = "Delivered ✓ (Handoff Complete)"
        self.expanded_window_title = "Delivered ✓ — Handoff Complete"
        self.expanded_stops_away = "● Completed by #{volunteer_display_name} • Thank you for building solidarity!"
        save! if persisted?
      end
    end
  end

  def pickup_stops
    route_stops.where(stop_type: "pickup").order(:stop_number)
  end

  def dropoff_stop
    route_stops.find_by(stop_type: "dropoff")
  end

  def all_partners_staged?
    pickups = pickup_stops.to_a
    pickups.any? && pickups.all?(&:partner_staged?)
  end

  def all_pickups_confirmed?
    pickups = pickup_stops.to_a
    pickups.any? && pickups.all? { |s| s.confirmed? || s.completed? }
  end

  def volunteer_display_name
    volunteer&.name.presence || assigned_volunteer_name.presence || "Marcus Vance"
  end

  def recompute_dynamic_window_from_stops!
    pickups = pickup_stops.to_a
    staged_count = pickups.count(&:partner_staged?)
    confirmed_count = pickups.count { |s| s.confirmed? || s.completed? }
    total_pickups = pickups.size

    if delivered?
      self.milestone_step = 4
      self.window_headline = "Delivered ✓ (Handoff Complete)"
      self.expanded_window_title = "Delivered ✓ — Handoff Complete"
      self.expanded_stops_away = "● Completed by #{volunteer_display_name} • Handoff confirmed"
    elsif total_pickups.positive? && confirmed_count >= total_pickups
      self.narrowed = true
      self.milestone_step = 3
      self.state = "next_stop" if %w[awaiting_partner_staging shift_claimed ready_for_pickup hubs_loaded].include?(state)
      self.window_headline = "Window: 2:38 PM – 2:45 PM (You Are Next!)"
      self.expanded_window_title = "Next Stop! Arriving 2:38 PM – 2:45 PM"
      self.expanded_stops_away = "● Volunteer #{volunteer_display_name} picked up all #{total_pickups} hub stop(s) — heading to your block now!"
      dropoff_stop&.update!(scheduled_window: "2:38–2:45 PM") if persisted?
    elsif total_pickups.positive? && staged_count >= total_pickups
      self.crates_staged_at_ramp = true
      self.volunteer_dispatched_at ||= Time.current
      self.milestone_step = [milestone_step.to_i, 2].max
      self.state = "ready_for_pickup" if %w[awaiting_partner_staging shift_claimed].include?(state)
      remaining = [total_pickups - confirmed_count, 1].max
      self.window_headline = "Window: 2:35 PM – 2:50 PM (#{remaining} Stop#{'s' if remaining != 1} Away)"
      self.expanded_window_title = "Crates Staged • #{volunteer_display_name} Dispatched"
      self.expanded_stops_away = "● All #{total_pickups} partner hub(s) staged crates at ramp — #{volunteer_display_name} (#{shift_code}) en route"
    else
      pending_names = pickups.reject(&:partner_staged?).map(&:title)
      self.milestone_step = 1
      self.window_headline = "Order Sent to #{pending_names.first || 'Partner Hub'} (#{staged_count}/#{total_pickups} Staged)"
      self.expanded_window_title = "Partner Organization Pulling Your Items"
      self.expanded_stops_away = "● Waiting on #{pending_names.join(' & ')} to stage crates before #{volunteer_display_name} picks up"
    end

    save! if persisted?
    self
  end

  def narrow_window_after_stop_2!
    self.window_headline = "Window: 2:38 PM – 2:45 PM (You Are Next!)"
    self.expanded_window_title = "Next Stop! Arriving 2:38 PM – 2:45 PM"
    self.expanded_stops_away = "● Volunteer #{volunteer_display_name.split.first} just completed Stop #2 — heading to your block now!"
    self.narrowed = true
    self.milestone_step = 3
    self.state = "next_stop" if %w[awaiting_partner_staging shift_claimed ready_for_pickup hubs_loaded].include?(state)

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
    dropoff_stop&.update!(handoff_note: handoff_instructions) if persisted?
    handoff_instructions
  end

  def completed_stops_count
    route_stops.where(state: %w[confirmed completed]).count
  end

  def as_mesh_payload
    stops = route_stops.includes(:hub, :partner_organization).order(:stop_number)
    {
      id: id,
      batch_code: batch_code,
      shift_code: shift_code,
      route_title: route_title,
      state: state,
      milestone_step: milestone_step,
      narrowed: narrowed,
      crates_staged_at_ramp: crates_staged_at_ramp,
      all_partners_staged: all_partners_staged?,
      assigned_volunteer_id: volunteer_id,
      assigned_volunteer_name: volunteer_display_name,
      assigned_loop_key: assigned_loop_key,
      window_headline: window_headline,
      expanded_window_title: expanded_window_title,
      expanded_stops_away: expanded_stops_away,
      handoff_instructions: handoff_instructions,
      dropoff_block_label: dropoff_block_label,
      total_weight_lbs: care_basket&.total_weight_lbs.to_f,
      total_meals: care_basket&.total_meals.to_i,
      partner_notified_at: partner_notified_at&.iso8601,
      volunteer_dispatched_at: volunteer_dispatched_at&.iso8601,
      updated_at: updated_at&.iso8601,
      stops: stops.map(&:as_mesh_payload)
    }
  end
end
