# frozen_string_literal: true

module Partner
  class BatchesController < ApplicationController
    def index
      authorize Delivery, :index?
      batches = Delivery.order(:id)
      render json: {
        batches: batches.map { |b| { id: b.id, batch_code: b.batch_code, route_title: b.route_title, crates_staged_at_ramp: b.crates_staged_at_ramp, state: b.state } }
      }
    end

    def show
      batch = Delivery.find(params[:id])
      authorize batch, :show?
      render json: { id: batch.id, batch_code: batch.batch_code, crates_staged_at_ramp: batch.crates_staged_at_ramp, state: batch.state }
    end

    def verify_crates
      batch = Delivery.find_by(id: params[:id]) || Delivery.find_by(batch_code: params[:id]) || Delivery.first!
      authorize batch, :verify_crates?
      result = VerifyAndStageCratesService.new(delivery: batch, user: Current.user).call

      if result.success?
        render json: { status: "staged", batch_code: result.delivery.batch_code, crates_staged_at_ramp: true }
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end
  end
end
