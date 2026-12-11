# frozen_string_literal: true

class InterNodeRequest < ApplicationRecord
  include AASM

  validates :request_code, presence: true, uniqueness: true
  validates :requesting_node_code, presence: true
  validates :requesting_node_name, presence: true
  validates :need_summary, presence: true

  aasm column: :state do
    state :open, initial: true
    state :dispatched
    state :fulfilled

    event :dispatch_transfer do
      transitions from: %i[open dispatched], to: :dispatched
      after do
        self.dispatched_at ||= Time.current
        save! if persisted?
      end
    end

    event :fulfill_transfer do
      transitions from: %i[open dispatched fulfilled], to: :fulfilled
      after do
        self.dispatched_at ||= Time.current
        save! if persisted?
      end
    end
  end
end
