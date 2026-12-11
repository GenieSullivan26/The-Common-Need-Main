# frozen_string_literal: true

class PartnerOrganizationPolicy < ApplicationPolicy
  def index? = admin_or_federation?
  def create? = admin_or_federation?
  def approve? = admin_or_federation?
  def suspend? = admin_or_federation?
  def manage_hub? = verified_partner?
end
