# frozen_string_literal: true

require "securerandom"

class EventRsvp < ApplicationRecord
  belongs_to :calendar_event
  belongs_to :user, optional: true

  validates :attendee_name, presence: true
  validates :party_size, numericality: { greater_than_or_equal_to: 1, less_than_or_equal_to: 12 }
  validates :checkin_code, presence: true, uniqueness: true

  before_validation :assign_checkin_code, on: :create

  private

  def assign_checkin_code
    self.checkin_code ||= "CN-RSVP-#{SecureRandom.alphanumeric(6).upcase}"
  end
end
