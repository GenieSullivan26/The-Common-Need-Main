# frozen_string_literal: true

class PortalPolicy < ApplicationPolicy
  def show?
    true
  end

  def member?
    true
  end

  def volunteer?
    authenticated? && volunteer?
  end

  def partner?
    authenticated? && verified_partner?
  end

  def local_node_admin?
    authenticated? && super
  end

  def federation?
    authenticated? && federation_admin?
  end
end
