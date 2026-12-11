# frozen_string_literal: true

class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  def index?
    false
  end

  def show?
    false
  end

  def create?
    false
  end

  def update?
    false
  end

  def destroy?
    false
  end

  private

  def authenticated?
    user.present?
  end

  def volunteer?
    user&.volunteer? || false
  end

  def verified_partner?
    user&.verified_partner? || false
  end

  def local_node_admin?
    user&.local_node_admin? || false
  end

  def federation_admin?
    user&.federation_admin? || false
  end

  def admin_or_federation?
    user&.admin_or_federation? || false
  end
end
