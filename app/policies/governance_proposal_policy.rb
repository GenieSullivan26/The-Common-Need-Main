# frozen_string_literal: true

class GovernanceProposalPolicy < ApplicationPolicy
  def index? = true
  def show? = true
  def vote? = true
  def create? = admin_or_federation?
end
