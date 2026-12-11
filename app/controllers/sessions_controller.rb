# frozen_string_literal: true

class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create destroy]
  skip_after_action :verify_authorized

  def new
    redirect_to "/login"
  end

  def create
    email = params[:email_address].presence || params[:email].to_s
    password = params[:password].to_s
    user = User.authenticate_by(email_address: email.strip.downcase, password: password)

    unless user
      respond_to do |format|
        format.json { render json: { authenticated: false, error: "Invalid email or password" }, status: :unprocessable_entity }
        format.any { redirect_to "/login", alert: "Invalid email or password" }
      end
      return
    end

    start_new_session_for(user)
    instance = LocalInstanceResolverService.resolve(user.address)
    requested_role = normalize_role(params[:user_type] || params[:role])
    target_role = if requested_role && user.can_access_pwa_role?(requested_role)
                    requested_role
                  else
                    user.primary_role.presence || "member"
                  end

    payload = {
      authenticated: true,
      user_type: target_role,
      allowed_roles: user.allowed_pwa_roles,
      organization_node: instance[:node_code],
      instance_name: instance[:name],
      instance_host: instance[:host],
      redirect_path: "/?role=#{target_role}",
      user: {
        id: user.id,
        name: user.name,
        email: user.email_address,
        address: user.address,
        node_code: instance[:node_code],
        roles: user.roles
      }
    }

    respond_to do |format|
      format.json { render json: payload, status: :ok }
      format.any { redirect_to payload[:redirect_path] }
    end
  end

  def destroy
    terminate_session
    respond_to do |format|
      format.json { render json: { signed_out: true }, status: :ok }
      format.any { redirect_to "/?role=member&signed_out=1" }
    end
  end

  private

  def normalize_role(raw)
    case raw.to_s.downcase.strip
    when "member" then "member"
    when "volunteer" then "volunteer"
    when "partner", "nonprofit" then "nonprofit"
    when "local_node", "localnode", "node_admin" then "localnode"
    when "federation", "network" then "network"
    end
  end
end
