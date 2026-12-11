# frozen_string_literal: true

class CalendarEventPolicy < ApplicationPolicy
  def index? = true
  def show? = true
  def rsvp? = true
  def create? = verified_partner?
  def update? = verified_partner?
  def destroy? = verified_partner?
end
