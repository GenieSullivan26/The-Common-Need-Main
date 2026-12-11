# frozen_string_literal: true

class TimebankEntryPolicy < ApplicationPolicy
  def index? = authenticated? && volunteer?
  def claim? = authenticated? && volunteer?
end
