# frozen_string_literal: true

class RouteStop < ApplicationRecord
  include AASM

  belongs_to :delivery, inverse_of: :route_stops
  belongs_to :hub, optional: true
  belongs_to :partner_organization, optional: true
  belongs_to :staged_by, class_name: "User", optional: true

  validates :stop_number, presence: true, numericality: { greater_than_or_equal_to: 1 }
  validates :stop_type, inclusion: { in: %w[pickup dropoff] }
  validates :title, presence: true

  scope :pickups, -> { where(stop_type: "pickup").order(:stop_number) }
  scope :dropoffs, -> { where(stop_type: "dropoff").order(:stop_number) }
  scope :for_hub_slug, lambda { |slug|
    return all if slug.blank? || slug.to_s == "all"

    joins(:hub).where(hubs: { slug: slug.to_s })
  }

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
        if delivery
          if stop_number == 2 && delivery.route_stops.where(stop_type: "pickup").count <= 2
            delivery.narrow_window_after_stop_2!
          elsif delivery.all_pickups_confirmed?
            delivery.recompute_dynamic_window_from_stops!
          end
        end
      end
    end

    event :complete do
      transitions from: %i[pending confirmed completed], to: :completed
      after do
        self.confirmed_at ||= Time.current
        self.confirmed_badge_text ||= "✓ Delivered #{confirmed_at.strftime('%-I:%M %p')}"
        save! if persisted?
      end
    end
  end

  def pickup?
    stop_type == "pickup"
  end

  def dropoff?
    stop_type == "dropoff"
  end

  def mark_partner_staged!(by: nil)
    update!(
      partner_staged: true,
      partner_staged_at: Time.current,
      staged_by: by
    )
    self
  end

  def hub_slug
    hub&.slug
  end

  def partner_name
    partner_organization&.name || hub&.title || title
  end

  def latitude
    coordinates&.y
  end

  def longitude
    coordinates&.x
  end

  def as_mesh_payload
    {
      id: id,
      stop_number: stop_number,
      stop_type: stop_type,
      title: title,
      subtitle: subtitle,
      address_label: address_label,
      hub_id: hub_id,
      hub_slug: hub_slug,
      partner_organization_id: partner_organization_id,
      partner_name: partner_name,
      manifest_summary: manifest_summary,
      parcel_summary: parcel_summary,
      items_manifest: Array(items_manifest),
      partner_staged: partner_staged,
      partner_staged_at: partner_staged_at&.iso8601,
      handoff_note: handoff_note,
      scheduled_window: scheduled_window,
      confirmed_badge_text: confirmed_badge_text,
      confirmed_at: confirmed_at&.iso8601,
      state: state
    }
  end
end
