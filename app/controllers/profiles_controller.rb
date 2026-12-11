# frozen_string_literal: true

class ProfilesController < ApplicationController
  skip_after_action :verify_authorized

  def update
    address = params[:address].to_s.strip
    if address.empty?
      render json: { error: "Address or ZIP code is required" }, status: :unprocessable_entity
      return
    end

    instance = LocalInstanceResolverService.resolve(address)
    Current.user.update!(address: address, node_code: instance[:node_code])

    render json: {
      updated_profile: true,
      address: Current.user.address,
      organization_node: instance[:node_code],
      instance_name: instance[:name],
      instance_host: instance[:host]
    }, status: :ok
  end
end
