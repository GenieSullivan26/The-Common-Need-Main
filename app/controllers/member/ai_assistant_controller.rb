# frozen_string_literal: true

module Member
  class AiAssistantController < ApplicationController
    allow_unauthenticated_access

    def chat
      authorize :portal, :member?
      result = ResourceNavigatorService.new(node_code: current_local_node_code).call(
        prompt: params[:prompt].to_s,
        extra_live_items: Array(params[:extra_live_items])
      )
      render json: result
    end

    def generate_paperwork
      authorize :portal, :member?
      basket = CareBasket.find_by(user: Current.user, state: "open") || CareBasket.where(state: "open").first
      service = LocalAiPaperworkService.new(node_code: current_local_node_code)
      packet = service.generate_encrypted_packet(
        template_name: params[:template_name].presence || CommonNeed::PAPERWORK_TEMPLATES.first,
        household_size: (params[:household_size] || 3).to_i,
        preferred_language: params[:preferred_language].presence || "English / Español",
        situation_summary: params[:situation_summary].to_s,
        delivery_mode: params[:delivery_mode].presence || "download",
        care_basket: basket
      )
      render json: packet.except(:attached_basket_item).merge(
        attached_basket_item_id: packet[:attached_basket_item]&.id
      ), status: :created
    end
  end
end
