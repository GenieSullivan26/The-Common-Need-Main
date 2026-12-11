# frozen_string_literal: true

class ModerationFlag < ApplicationRecord
  belongs_to :resolved_by, class_name: "User", optional: true

  validates :title, presence: true
  validates :reason, presence: true
  validates :status, inclusion: { in: %w[open resolved dismissed] }

  scope :open_flags, -> { where(status: "open") }

  def resolve!(by:)
    update!(status: "resolved", resolved_by: by, resolved_at: Time.current)
  end
end
