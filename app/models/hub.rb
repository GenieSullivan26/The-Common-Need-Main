# frozen_string_literal: true

class Hub < ApplicationRecord
  include AASM

  belongs_to :partner_organization, optional: true
  has_many :service_items, -> { order(:display_order, :id) }, dependent: :destroy, inverse_of: :hub
  has_many :route_stops, dependent: :nullify
  has_many :calendar_events, dependent: :nullify

  validates :slug, presence: true, uniqueness: true
  validates :title, presence: true
  validates :member_audit_score, numericality: { greater_than_or_equal_to: 0.0, less_than_or_equal_to: 5.0 }

  scope :ordered, -> { order(:display_order, :id) }
  scope :verified_hubs, -> { where(verification_status: "verified") }
  scope :pending_moderation, -> { where(verification_status: %w[pending on_hold]) }
  scope :with_category, ->(cat_key) { where("? = ANY(category_keys)", cat_key.to_s) }
  scope :within_radius_meters, lambda { |lat, lng, radius_meters = 12_000|
    where(
      "ST_DWithin(coordinates, ST_SetSRID(ST_MakePoint(?, ?), 4326)::geography, ?)",
      lng.to_f,
      lat.to_f,
      radius_meters.to_i
    )
  }

  aasm column: :verification_status do
    state :pending
    state :verified, initial: true
    state :on_hold

    event :verify_partner do
      transitions from: %i[pending on_hold verified], to: :verified
    end

    event :hold_partner do
      transitions from: %i[pending verified on_hold], to: :on_hold
    end
  end

  def title_text
    title.to_s
  end

  def subtitle_text
    subtitle.presence || "#{categories_summary} • #{formatted_distance_miles} mi away"
  end

  def formatted_distance_miles
    val = distance_miles.to_f
    val == val.to_i ? val.to_i.to_s : val.to_s
  end

  def formatted_audit_score
    score = member_audit_score.to_f
    if (score * 100).round % 10 == 0
      format("%.1f", score)
    else
      format("%.2f", score)
    end
  end

  def latitude
    coordinates&.y
  end

  def longitude
    coordinates&.x
  end
end
