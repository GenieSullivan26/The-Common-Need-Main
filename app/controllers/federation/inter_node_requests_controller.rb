# frozen_string_literal: true

module Federation
  class InterNodeRequestsController < ApplicationController
    def index
      authorize InterNodeRequest, :index?
      render json: { requests: InterNodeRequest.order(:id).as_json }
    end

    def dispatch_transfer
      req = InterNodeRequest.find(params[:id])
      authorize req, :dispatch_transfer?
      result = DispatchInterNodeTransferService.new(
        inter_node_request: req,
        source_node_codes: params[:source_node_codes]
      ).call

      if result.success?
        SolidarityMeshChannel.broadcast_inter_node_transfer(result.inter_node_request)
        render json: { status: "dispatched", request: result.inter_node_request.as_json }
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end
  end
end
