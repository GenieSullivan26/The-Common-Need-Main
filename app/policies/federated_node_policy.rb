# frozen_string_literal: true

class FederatedNodePolicy < ApplicationPolicy
  def index? = admin_or_federation?
  def create? = admin_or_federation?
  def telemetry? = true
end
