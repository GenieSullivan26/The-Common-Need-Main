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
      service_item = ServiceItem.find_by(id: params[:service_item_id])
      item = basket.care_basket_items.find_or_initialize_by(item_name: params[:item_name].to_s.strip)
      item.service_item ||= service_item
      item.hub_slug = params[:hub_slug].presence || service_item&.hub&.slug || item.hub_slug
      item.hub = Hub.find_by(slug: item.hub_slug) if item.hub_slug.present?
      item.hub_label = params[:hub_label].presence || service_item&.basket_hub_label || item.hub&.short_name || "East Oakland Hub"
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
      sync_inline_items_if_provided!(basket)

      result = CreateDeliveryService.new(
        care_basket: basket.reload,
        user: Current.user,
        params: params.permit(:bring_up_porch_steps, :wait_60s_at_door, :dropoff_block_label, :latitude, :longitude, :income, :price, :payment_method)
      ).call

      if result.success?
        delivery = result.delivery
        render json: {
          status: delivery.state,
          batch_code: delivery.batch_code,
          shift_code: delivery.shift_code,
          assigned_volunteer_name: delivery.volunteer_display_name,
          assigned_loop_key: delivery.assigned_loop_key,
          window_headline: delivery.window_headline,
          handoff_instructions: delivery.handoff_instructions,
          zero_means_testing: true,
          delivery: delivery.as_mesh_payload
        }, status: :created
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end

    private

    def current_basket
      CareBasket.find_by(user: Current.user, state: "open") ||
        CareBasket.where(state: "open").order(id: :desc).first ||
        CareBasket.create!(user: Current.user, routing_node_code: current_local_node_code)
    end

    def sync_inline_items_if_provided!(basket)
      raw_items = params[:items]
      return unless raw_items.is_a?(Array) && raw_items.any?

      basket.care_basket_items.destroy_all
      raw_items.each do |entry|
        next unless entry.respond_to?(:[])

        name = (entry[:item_name] || entry["item_name"]).to_s.strip
        next if name.empty?

        slug = (entry[:hub_slug] || entry["hub_slug"]).to_s.strip.presence
        hub_label = (entry[:hub_label] || entry["hub_label"]).to_s.strip.presence
        qty = [(entry[:quantity] || entry["quantity"] || 1).to_i, 1].max
        badge = (entry[:badge_summary] || entry["badge_summary"]).to_s.strip.presence || "Solidarity Share"
        svc_id = entry[:service_item_id] || entry["service_item_id"]

        basket.care_basket_items.create!(
          item_name: name,
          hub_slug: slug,
          hub_label: hub_label,
          badge_summary: badge,
          service_item_id: svc_id,
          quantity: qty
        )
      end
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
        items: basket.care_basket_items.includes(:hub, :partner_organization).map do |i|
          {
            id: i.id,
            item_name: i.item_name,
            hub_slug: i.hub_slug,
            hub_label: i.hub_label,
            partner_name: i.partner_organization&.name || i.hub&.title,
            badge_summary: i.badge_summary,
            quantity: i.quantity
          }
        end
      }
    end
  end
end
