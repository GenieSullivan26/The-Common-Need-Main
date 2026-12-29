# frozen_string_literal: true

class User < ApplicationRecord
  VALID_ROLES = %w[member volunteer partner local_node_admin federation_admin].freeze

  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :partner_organizations, foreign_key: :owner_id, inverse_of: :owner, dependent: :nullify
  has_many :care_baskets, dependent: :nullify
  has_many :deliveries, dependent: :nullify
  has_many :volunteer_deliveries, class_name: "Delivery", foreign_key: :volunteer_id, inverse_of: :volunteer, dependent: :nullify
  has_many :timebank_entries, dependent: :nullify
  has_many :event_rsvps, dependent: :nullify
  has_many :governance_votes, dependent: :destroy
  has_many :organization_ratings, dependent: :nullify

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true
  validate :validate_roles_subset

  def member?
    true
  end

  def volunteer?
    has_role?("volunteer") || local_node_admin? || federation_admin?
  end

  def partner?
    has_role?("partner") || verified_partner? || local_node_admin? || federation_admin?
  end

  def verified_partner?
    return true if local_node_admin? || federation_admin?

    partner_organizations.verified.exists?
  end

  def local_node_admin?
    has_role?("local_node_admin") || federation_admin?
  end

  def federation_admin?
    has_role?("federation_admin")
  end

  def admin_or_federation?
    local_node_admin? || federation_admin?
  end

  def has_role?(role_name)
    Array(roles).include?(role_name.to_s)
  end

  def allowed_pwa_roles
    permitted = ["member"]
    permitted << "volunteer" if volunteer?
    permitted << "nonprofit" if partner?
    permitted << "localnode" if local_node_admin?
    permitted << "network" if federation_admin?
    permitted
  end

  def can_access_pwa_role?(pwa_role)
    allowed_pwa_roles.include?(pwa_role.to_s)
  end

  private

  def validate_roles_subset
    invalid = Array(roles).map(&:to_s) - VALID_ROLES
    errors.add(:roles, "contains unsupported roles: #{invalid.join(', ')}") if invalid.any?
  end
end
