# frozen_string_literal: true

class DeliveryPolicy < ApplicationPolicy
  def index? = authenticated? && (volunteer? || verified_partner?)
  def show? = authenticated? && (volunteer? || verified_partner? || record&.user_id == user&.id)
  def offline_bundle? = true
  def confirm_stop? = authenticated? && volunteer?
  def verify_crates? = authenticated? && verified_partner?
end
