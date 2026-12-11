# frozen_string_literal: true

class InterNodeRequestPolicy < ApplicationPolicy
  def index? = admin_or_federation?
  def dispatch_transfer? = admin_or_federation?
end
