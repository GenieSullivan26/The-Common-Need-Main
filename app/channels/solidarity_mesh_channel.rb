# frozen_string_literal: true

class SolidarityMeshChannel < ApplicationCable::Channel
  def subscribed
    node_code = params[:node_code].presence || CommonNeed.local_node_code
    stream_from self.class.node_stream(node_code)

    if params[:hub_slug].present?
      stream_from self.class.partner_stream(params[:hub_slug])
    end

    if params[:loop_key].present?
      stream_from self.class.volunteer_stream(params[:loop_key])
    end

    stream_from self.class.federation_stream if params[:federation].present?
  end

  class << self
    def node_stream(node_code = CommonNeed.local_node_code)
      "solidarity_mesh:node:#{node_code}"
    end

    def partner_stream(hub_slug)
      "solidarity_mesh:partner:#{hub_slug}"
    end

    def volunteer_stream(loop_key)
      "solidarity_mesh:volunteer:#{loop_key}"
    end

    def federation_stream
      "solidarity_mesh:federation"
    end

    def broadcast_order_placed(delivery, node_code: CommonNeed.local_node_code)
      payload = {
        event: "member_order_placed",
        node_code: node_code,
        delivery: delivery.as_mesh_payload,
        timestamp: Time.current.iso8601
      }
      broadcast_to(node_stream(node_code), payload)
      delivery.pickup_stops.includes(:hub).each do |stop|
        next unless stop.hub_slug.present?

        broadcast_to(partner_stream(stop.hub_slug), payload.merge(target_hub_slug: stop.hub_slug))
      end
      broadcast_to(volunteer_stream(delivery.assigned_loop_key), payload)
      payload
    end

    def broadcast_partner_staged(delivery, route_stop, node_code: CommonNeed.local_node_code)
      payload = {
        event: "partner_crates_staged",
        node_code: node_code,
        target_hub_slug: route_stop.hub_slug,
        route_stop: route_stop.as_mesh_payload,
        delivery: delivery.as_mesh_payload,
        all_partners_staged: delivery.all_partners_staged?,
        timestamp: Time.current.iso8601
      }
      broadcast_to(node_stream(node_code), payload)
      broadcast_to(partner_stream(route_stop.hub_slug), payload) if route_stop.hub_slug.present?
      broadcast_to(volunteer_stream(delivery.assigned_loop_key), payload)
      payload
    end

    def broadcast_stop_confirmed(delivery, route_stop, node_code: CommonNeed.local_node_code)
      payload = {
        event: "volunteer_stop_confirmed",
        node_code: node_code,
        route_stop: route_stop.as_mesh_payload,
        delivery: delivery.as_mesh_payload,
        timestamp: Time.current.iso8601
      }
      broadcast_to(node_stream(node_code), payload)
      broadcast_to(partner_stream(route_stop.hub_slug), payload) if route_stop.hub_slug.present?
      broadcast_to(volunteer_stream(delivery.assigned_loop_key), payload)
      payload
    end

    def broadcast_delivery_completed(delivery, node_code: CommonNeed.local_node_code)
      payload = {
        event: "delivery_completed",
        node_code: node_code,
        delivery: delivery.as_mesh_payload,
        timestamp: Time.current.iso8601
      }
      broadcast_to(node_stream(node_code), payload)
      delivery.pickup_stops.includes(:hub).each do |stop|
        broadcast_to(partner_stream(stop.hub_slug), payload) if stop.hub_slug.present?
      end
      broadcast_to(volunteer_stream(delivery.assigned_loop_key), payload)
      payload
    end

    def broadcast_shift_claimed(shift, node_code: CommonNeed.local_node_code)
      payload = {
        event: "volunteer_shift_claimed",
        node_code: node_code,
        shift: shift.as_mesh_payload,
        timestamp: Time.current.iso8601
      }
      broadcast_to(node_stream(node_code), payload)
      broadcast_to(volunteer_stream(shift.loop_key), payload)
      payload
    end

    def broadcast_partner_approved(partner_org, node_code: CommonNeed.local_node_code)
      payload = {
        event: "partner_approved",
        node_code: node_code,
        partner_organization: {
          id: partner_org.id,
          name: partner_org.name,
          ein_number: partner_org.ein_number,
          hub_address: partner_org.hub_address,
          verification_status: partner_org.verification_status
        },
        timestamp: Time.current.iso8601
      }
      broadcast_to(node_stream(node_code), payload)
      payload
    end

    def broadcast_surplus_updated(service_item, action: "created", node_code: CommonNeed.local_node_code)
      payload = {
        event: "surplus_item_#{action}",
        node_code: node_code,
        service_item: {
          id: service_item.id,
          title: service_item.title,
          category_key: service_item.category_key,
          stock_quantity: service_item.stock_quantity,
          hub_slug: service_item.hub&.slug,
          hub_title: service_item.hub&.short_name
        },
        timestamp: Time.current.iso8601
      }
      broadcast_to(node_stream(node_code), payload)
      payload
    end

    def broadcast_event_updated(calendar_event, action: "created", node_code: CommonNeed.local_node_code)
      payload = {
        event: "calendar_event_#{action}",
        node_code: node_code,
        calendar_event: {
          id: calendar_event.id,
          title: calendar_event.title,
          day_label: calendar_event.day_label,
          hub_slug: calendar_event.hub&.slug
        },
        timestamp: Time.current.iso8601
      }
      broadcast_to(node_stream(node_code), payload)
      payload
    end

    def broadcast_organization_rated(hub, rating, node_code: CommonNeed.local_node_code)
      payload = {
        event: "organization_rated",
        node_code: node_code,
        hub: {
          id: hub.id,
          slug: hub.slug,
          member_audit_score: hub.member_audit_score.to_f,
          ratings_count: hub.ratings_count
        },
        rating: {
          id: rating.id,
          score: rating.score,
          reviewer_alias: rating.reviewer_alias,
          tags: Array(rating.tags),
          comment: rating.comment.to_s,
          created_at: rating.created_at&.iso8601
        },
        timestamp: Time.current.iso8601
      }
      broadcast_to(node_stream(node_code), payload)
      payload
    end

    def broadcast_inter_node_transfer(request_record, node_code: CommonNeed.local_node_code)
      payload = {
        event: "inter_node_transfer_dispatched",
        node_code: node_code,
        request: {
          id: request_record.id,
          request_code: request_record.request_code,
          requesting_node_code: request_record.requesting_node_code,
          source_node_codes: Array(request_record.source_node_codes),
          need_summary: request_record.need_summary,
          state: request_record.state
        },
        household_pii_bytes: 0,
        timestamp: Time.current.iso8601
      }
      FederationTelemetryService.new.validate_no_pii!(payload)
      broadcast_to(node_stream(node_code), payload)
      broadcast_to(federation_stream, payload)
      payload
    end

    def broadcast_telemetry_update(telemetry)
      safe_payload = {
        event: "federation_telemetry_updated",
        telemetry: telemetry,
        household_pii_bytes: 0,
        timestamp: Time.current.iso8601
      }
      FederationTelemetryService.new.validate_no_pii!(safe_payload)
      broadcast_to(federation_stream, safe_payload)
      broadcast_to(node_stream(CommonNeed.local_node_code), safe_payload)
      safe_payload
    end

    private

    def broadcast_to(stream_name, payload)
      return unless defined?(ActionCable) && ActionCable.respond_to?(:server) && ActionCable.server

      ActionCable.server.broadcast(stream_name, payload)
    end
  end
end
