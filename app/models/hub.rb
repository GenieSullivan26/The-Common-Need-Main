# frozen_string_literal: true

class Hub < ApplicationRecord
  include AASM

  belongs_to :partner_organization, optional: true
  has_many :service_items, -> { order(:display_order, :id) }, dependent: :destroy, inverse_of: :hub
  has_many :route_stops, dependent: :nullify
  has_many :calendar_events, dependent: :nullify
  has_many :organization_ratings, -> { order(created_at: :desc, id: :desc) }, dependent: :destroy, inverse_of: :hub

  validates :slug, presence: true, uniqueness: true
  validates :title, presence: true
  validates :member_audit_score, numericality: { greater_than_or_equal_to: 0.0, less_than_or_equal_to: 5.0 }
  validate :validate_category_keys_subset

  scope :ordered, -> { order(:display_order, :id) }
  scope :verified_hubs, -> { where(verification_status: "verified") }
  scope :for_instance, ->(code) { code.present? ? where(node_code: code.to_s) : all }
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

  def calendar_org_slug
    slug.to_s.tr("-", "_")
  end

  def recalculate_audit_score!
    cnt = organization_ratings.count
    if cnt.positive?
      avg = organization_ratings.average(:score).to_f.round(2)
      update_columns(member_audit_score: avg, ratings_count: cnt, updated_at: Time.current)
    else
      update_columns(ratings_count: 0, updated_at: Time.current)
    end
  end

  private

  def validate_category_keys_subset
    invalid = Array(category_keys).map(&:to_s) - CommonNeed::ORGANIZATION_TAXONOMY_CATEGORIES
    errors.add(:category_keys, "contains unsupported categories: #{invalid.join(', ')}") if invalid.any?
  end
end
