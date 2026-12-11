# frozen_string_literal: true

class AdminJobsPolicy < ApplicationPolicy
  def access?
    authenticated? && admin_or_federation?
  end
end
