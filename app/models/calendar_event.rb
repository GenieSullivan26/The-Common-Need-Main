# frozen_string_literal: true

class CalendarEvent < ApplicationRecord
  belongs_to :hub, optional: true
  belongs_to :published_by, class_name: "User", optional: true
  has_many :event_rsvps, dependent: :destroy

  validates :day_label, presence: true
  validates :date_time_badge, presence: true
  validates :org_slug, presence: true
  validates :topic_key, presence: true
  validates :category_chip, presence: true
  validates :title, presence: true
  validates :host_sub, presence: true
  validates :location, presence: true
  validates :description, presence: true

  scope :ordered, -> { order(:display_order, :id) }

  def latitude
    coordinates&.y
  end

  def longitude
    coordinates&.x
  end
end
