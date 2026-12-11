# frozen_string_literal: true

module Partner
  class SurplusItemsController < ApplicationController
    def index
      authorize ServiceItem, :create?
      items = ServiceItem.in_stock.order(live_surplus: :desc, id: :desc).limit(30)
      render json: {
        items: items.map { |i| { id: i.id, name: i.title, category: i.category_key, tags: i.dietary_and_safety_tags, stock_quantity: i.stock_quantity, live_surplus: i.live_surplus? } }
      }
    end

    def create
      authorize ServiceItem, :create?
      hub = Hub.find_by(id: params[:hub_id]) || Hub.verified_hubs.ordered.first!
      result = PostSurplusItemService.new(hub: hub, user: Current.user, params: params.permit(:title, :name, :stock_quantity, :quantity, :category_key, :category, :dietary_and_safety_tags, :weight_lbs)).call

      if result.success?
        item = result.service_item
        SolidarityMeshChannel.broadcast_surplus_updated(item, action: "created")
        render json: {
          status: "created",
          id: item.id,
          name: item.title,
          stock_quantity: item.stock_quantity,
          category: item.category_key,
          tags: item.dietary_and_safety_tags
        }, status: :created
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end

    def destroy
      item = ServiceItem.find(params[:id])
      authorize item, :destroy?
      SolidarityMeshChannel.broadcast_surplus_updated(item, action: "deleted")
      item.destroy!
      render json: { status: "deleted", id: item.id }
    end
  end
end
