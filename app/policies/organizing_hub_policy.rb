# frozen_string_literal: true

class OrganizingHubPolicy < ApplicationPolicy
  def show? = verified_partner?
  def create_cohort? = verified_partner?
end
