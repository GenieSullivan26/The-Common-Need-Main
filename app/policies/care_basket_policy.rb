# frozen_string_literal: true

class CareBasketPolicy < ApplicationPolicy
  # Unconditional solidarity: zero means-testing!
  def index? = true
  def show? = true
  def create? = true
  def update? = true
  def destroy? = true
  def checkout? = true
end
