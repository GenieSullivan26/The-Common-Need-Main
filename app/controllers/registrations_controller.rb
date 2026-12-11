# frozen_string_literal: true

class RegistrationsController < ApplicationController
  allow_unauthenticated_access only: %i[create]
  skip_after_action :verify_authorized

  def create
    email = (params[:email_address].presence || params[:email]).to_s.strip.downcase
    name = params[:name].to_s.strip
    address = params[:address].to_s.strip
    password = params[:password].to_s

    if name.empty? || address.empty? || email.empty? || password.length < 4
      render json: { authenticated: false, error: "Name, email, street address/ZIP, and password (4+ chars) are required." }, status: :unprocessable_entity
      return
    end

    instance = LocalInstanceResolverService.resolve(address)
    requested_type = params[:user_type].to_s.downcase
    roles = ["member"]
    roles << "volunteer" if requested_type == "volunteer"
    roles << "partner" if %w[partner nonprofit].include?(requested_type)

    user = User.create!(
      email_address: email,
      name: name,
      address: address,
      password: password,
      node_code: instance[:node_code],
      primary_role: requested_type == "volunteer" ? "volunteer" : "member",
      roles: roles.uniq
    )

    start_new_session_for(user)

    render json: {
      authenticated: true,
      created_account: true,
      user_type: user.primary_role,
      allowed_roles: user.allowed_pwa_roles,
      organization_node: instance[:node_code],
      instance_name: instance[:name],
      instance_host: instance[:host],
      user: {
        id: user.id,
        name: user.name,
        email: user.email_address,
        address: user.address,
        node_code: instance[:node_code],
        roles: user.roles
      }
    }, status: :created
  rescue ActiveRecord::RecordInvalid => e
    render json: { authenticated: false, error: e.record.errors.full_messages.join(", ") }, status: :unprocessable_entity
  end
end
