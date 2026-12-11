# frozen_string_literal: true

module Admin
  class AnalyticsController < ApplicationController
    def show
      authorize :portal, :local_node_admin?
      render json: LocalNodeAnalyticsQuery.new.call
    end
  end
end
