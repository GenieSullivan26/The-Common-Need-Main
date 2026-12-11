# frozen_string_literal: true

module Member
  class CareBasketsController < ApplicationController
    allow_unauthenticated_access

    def show
      basket = current_basket
      authorize basket, :show?
      render json: serialize_basket(basket)
    end

    def update
      basket = current_basket
      authorize basket, :update?
      basket.update!(
        bring_up_porch_steps: ActiveModel::Type::Boolean.new.cast(params.fetch(:bring_up_porch_steps, basket.bring_up_porch_steps)),
        wait_60s_at_door: ActiveModel::Type::Boolean.new.cast(params.fetch(:wait_60s_at_door, basket.wait_60s_at_door))
      )
      basket.delivery&.update!(
        bring_up_porch_steps: basket.bring_up_porch_steps,
        wait_60s_at_door: basket.wait_60s_at_door
      )
      basket.delivery&.sync_handoff_from_flags!
      render json: serialize_basket(basket)
    end

    def add_item
      basket = current_basket
      authorize basket, :update?
      item = basket.care_basket_items.find_or_initialize_by(item_name: params[:item_name].to_s.strip)
      item.hub_label = params[:hub_label].presence || "East Oakland Hub"
      item.badge_summary = params[:badge_summary].presence || "Solidarity Share"
      item.quantity = item.persisted? ? item.quantity + 1 : (params[:quantity] || 1).to_i
      item.save!
      render json: serialize_basket(basket.reload), status: :created
    end

    def remove_item
      basket = current_basket
      authorize basket, :update?
      row = basket.care_basket_items.find_by(id: params[:item_id]) ||
            basket.care_basket_items.find_by(item_name: params[:item_name].to_s)
      row&.destroy!
      render json: serialize_basket(basket.reload)
    end

    def checkout
      basket = current_basket
      authorize basket, :checkout?
      result = CreateDeliveryService.new(
        care_basket: basket,
        user: Current.user,
        params: params.permit(:bring_up_porch_steps, :wait_60s_at_door, :dropoff_block_label, :latitude, :longitude, :income, :price, :payment_method)
      ).call

      if result.success?
        render json: {
          status: "dispatched",
          batch_code: result.delivery.batch_code,
          window_headline: result.delivery.window_headline,
          handoff_instructions: result.delivery.handoff_instructions,
          zero_means_testing: true
        }, status: :created
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end

    private

    def current_basket
      CareBasket.find_by(user: Current.user, state: "open") ||
        CareBasket.where(state: "open").first ||
        CareBasket.create!(user: Current.user, routing_node_code: current_local_node_code)
    end

    def serialize_basket(basket)
      {
        id: basket.id,
        state: basket.state,
        access_principle: basket.access_principle,
        bring_up_porch_steps: basket.bring_up_porch_steps,
        wait_60s_at_door: basket.wait_60s_at_door,
        handoff_summary: basket.handoff_summary,
        total_shares: basket.total_shares_count,
        items: basket.care_basket_items.map do |i|
          { id: i.id, item_name: i.item_name, hub_label: i.hub_label, badge_summary: i.badge_summary, quantity: i.quantity }
        end
      }
    end
  end
end
