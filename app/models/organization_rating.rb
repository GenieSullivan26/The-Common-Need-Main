# frozen_string_literal: true

class OrganizationRating < ApplicationRecord
  belongs_to :hub, inverse_of: :organization_ratings
  belongs_to :user, optional: true

  validates :score,
            presence: true,
            numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 5 }
  validates :reviewer_alias, presence: true, length: { maximum: 80 }
  validates :comment, length: { maximum: 600 }, allow_blank: true
  validates :node_code, presence: true

  scope :recent, -> { order(created_at: :desc, id: :desc) }

  after_commit :recalculate_hub_rating!, on: %i[create update destroy]

  def as_directory_json
    {
      id: id,
      hub_id: hub_id,
      hub_slug: hub&.slug,
      reviewer_alias: reviewer_alias,
      score: score,
      comment: comment.to_s,
      tags: Array(tags),
      node_code: node_code,
      created_at: created_at&.iso8601
    }
  end

  private

  def recalculate_hub_rating!
    return unless hub && !hub.destroyed? && hub.persisted?

    hub.recalculate_audit_score!
  end
end
