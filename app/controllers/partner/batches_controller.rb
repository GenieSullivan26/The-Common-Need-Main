# frozen_string_literal: true

module Partner
  class BatchesController < ApplicationController
    def index
      authorize Delivery, :index?
      hub_slug = params[:hub_slug].to_s.strip.presence
      deliveries = Delivery.includes(:volunteer, route_stops: %i[hub partner_organization]).order(id: :desc)

      batches = deliveries.flat_map do |delivery|
        stops = delivery.pickup_stops.to_a
        stops = stops.select { |s| s.hub_slug == hub_slug } if hub_slug && hub_slug != "all"
        stops.map do |stop|
          {
            id: delivery.id,
            batch_code: delivery.batch_code,
            shift_code: delivery.shift_code,
            route_title: delivery.route_title,
            assigned_volunteer_name: delivery.volunteer_display_name,
            assigned_loop_key: delivery.assigned_loop_key,
            crates_staged_at_ramp: stop.partner_staged?,
            all_partners_staged: delivery.all_partners_staged?,
            state: delivery.state,
            route_stop_id: stop.id,
            stop_number: stop.stop_number,
            hub_slug: stop.hub_slug,
            partner_name: stop.partner_name,
            parcel_summary: stop.parcel_summary,
            items_manifest: Array(stop.items_manifest),
            stop_state: stop.state
          }
        end
      end

      render json: { hub_slug: hub_slug || "all", batches: batches }
    end

    def show
      batch = find_batch(params[:id])
      authorize batch, :show?
      render json: batch.as_mesh_payload
    end

    def verify_crates
      batch = find_batch(params[:id])
      authorize batch, :verify_crates?
      result = VerifyAndStageCratesService.new(
        delivery: batch,
        user: Current.user,
        route_stop_id: params[:route_stop_id],
        hub_slug: params[:hub_slug]
      ).call

      if result.success?
        render json: {
          status: "staged",
          batch_code: result.delivery.batch_code,
          crates_staged_at_ramp: true,
          all_partners_staged: result.all_partners_staged,
          route_stop: result.route_stop&.as_mesh_payload,
          delivery: result.delivery.as_mesh_payload
        }
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end

    private

    def find_batch(identifier)
      Delivery.find_by(id: identifier) ||
        Delivery.find_by(batch_code: identifier) ||
        Delivery.find_by("batch_code ILIKE ?", "%#{identifier}%") ||
        Delivery.order(id: :desc).first!
    end
  end
end
