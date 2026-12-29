# frozen_string_literal: true

class OrganizationRatingPolicy < ApplicationPolicy
  def index? = true
  def create? = true
end
