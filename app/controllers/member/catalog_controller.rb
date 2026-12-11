# frozen_string_literal: true

module Member
  class CatalogController < ApplicationController
    allow_unauthenticated_access

    def index
      authorize ServiceItem, :index?
      items = CatalogItemsQuery.new(
        category_key: params[:category],
        search_text: params[:q],
        hub_id: params[:hub_id]
      ).cached_items

      render json: {
        node_code: current_local_node_code,
        count: items.size,
        items: items.map { |item| ItemCardPresenter.new(item).as_json }
      }
    end
  end
end
