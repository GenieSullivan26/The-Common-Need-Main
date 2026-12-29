# frozen_string_literal: true

class HubPolicy < ApplicationPolicy
  def index? = true
  def show? = true
  def rate? = true
end
