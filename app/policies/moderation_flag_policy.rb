# frozen_string_literal: true

class ModerationFlagPolicy < ApplicationPolicy
  def index? = admin_or_federation?
  def resolve? = admin_or_federation?
end
