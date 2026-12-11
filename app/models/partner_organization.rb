# frozen_string_literal: true

class PartnerOrganization < ApplicationRecord
  EIN_FORMAT_REGEX = /\A\d{2}-\d{7}\z/

  belongs_to :owner, class_name: "User", optional: true, inverse_of: :partner_organizations
  belongs_to :verified_by, class_name: "User", optional: true
  has_many :hubs, dependent: :nullify

  enum :verification_status, {
    pending: 0,
    verified: 1,
    suspended: 2
  }, default: :pending

  validates :name, presence: true
  validates :ein_number, presence: true, uniqueness: true, format: { with: EIN_FORMAT_REGEX }
  validates :hub_address, presence: true
  validates :collective_charter_accepted, acceptance: true

  def verify!(by:)
    update!(
      verification_status: :verified,
      verified_by: by,
      verified_at: Time.current
    )
    hubs.update_all(verification_status: "verified") if persisted?
    self
  end

  def suspend!
    update!(verification_status: :suspended)
    hubs.update_all(verification_status: "on_hold") if persisted?
    self
  end
end
