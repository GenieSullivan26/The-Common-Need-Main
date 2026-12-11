# frozen_string_literal: true

module Admin
  class ModerationsController < ApplicationController
    def index
      authorize ModerationFlag, :index?
      render json: { flags: ModerationFlag.order(:created_at).as_json }
    end

    def resolve
      flag = ModerationFlag.find(params[:id])
      authorize flag, :resolve?
      flag.resolve!(by: Current.user)
      render json: { status: "resolved", id: flag.id, resolved_at: flag.resolved_at }
    end
  end
end
