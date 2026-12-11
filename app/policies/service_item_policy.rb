# frozen_string_literal: true

class ServiceItemPolicy < ApplicationPolicy
  # Catalog browsing is unconditionally open; posting surplus requires verified partner
  def index? = true
  def show? = true
  def create? = verified_partner?
  def update? = verified_partner?
  def destroy? = verified_partner?
end
