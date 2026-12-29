# frozen_string_literal: true

class MeshStateController < ApplicationController
  allow_unauthenticated_access only: [:show]
  skip_after_action :verify_authorized

  def show
    render json: self.class.build_snapshot(
      hub_slug: params[:hub_slug],
      loop_key: params[:loop_key]
    )
  end

  def self.build_snapshot(hub_slug: nil, loop_key: nil)
    deliveries_scope = Delivery.includes(:volunteer, :care_basket, route_stops: %i[hub partner_organization]).order(id: :desc)
    deliveries = deliveries_scope.limit(20).to_a

    partner_batches = deliveries.flat_map do |delivery|
      delivery.pickup_stops.map do |stop|
        next if hub_slug.present? && hub_slug != "all" && stop.hub_slug != hub_slug

        {
          delivery_id: delivery.id,
          batch_code: delivery.batch_code,
          shift_code: delivery.shift_code,
          delivery_state: delivery.state,
          assigned_volunteer_name: delivery.volunteer_display_name,
          assigned_loop_key: delivery.assigned_loop_key,
          dropoff_block_label: delivery.dropoff_block_label,
          handoff_instructions: delivery.handoff_instructions,
          route_stop_id: stop.id,
          stop_number: stop.stop_number,
          hub_slug: stop.hub_slug,
          partner_name: stop.partner_name,
          parcel_summary: stop.parcel_summary,
          items_manifest: Array(stop.items_manifest),
          partner_staged: stop.partner_staged?,
          partner_staged_at: stop.partner_staged_at&.iso8601,
          stop_state: stop.state,
          confirmed_at: stop.confirmed_at&.iso8601
        }
      end.compact
    end

    volunteer_deliveries = if loop_key.present? && loop_key != "all"
                             deliveries.select { |d| d.assigned_loop_key == loop_key }
                           else
                             deliveries
                           end

    telemetry = FederationTelemetryService.new.aggregate_telemetry
    analytics = LocalNodeAnalyticsQuery.new.call

    {
      node_code: CommonNeed.local_node_code,
      generated_at: Time.current.iso8601,
      deliveries: deliveries.map(&:as_mesh_payload),
      partner_batches: partner_batches,
      volunteer_deliveries: volunteer_deliveries.map(&:as_mesh_payload),
      shifts: TimebankEntry.includes(:user).order(:id).map(&:as_mesh_payload),
      hubs: Hub.ordered.includes(:partner_organization).map do |h|
        {
          id: h.id,
          slug: h.slug,
          title: h.title,
          short_name: h.short_name,
          address: h.address,
          verification_status: h.verification_status,
          partner_organization_id: h.partner_organization_id,
          partner_name: h.partner_organization&.name || h.title,
          node_code: h.node_code,
          member_audit_score: h.member_audit_score.to_f,
          ratings_count: h.ratings_count,
          category_keys: Array(h.category_keys)
        }
      end,
      pending_partners: PartnerOrganization.pending.order(:created_at).map do |p|
        { id: p.id, name: p.name, ein_number: p.ein_number, hub_address: p.hub_address, status: p.verification_status }
      end,
      moderation_flags: ModerationFlag.order(:id).map do |f|
        { id: f.id, title: f.title, reason: f.reason, status: f.status }
      end,
      governance_proposals: GovernanceProposal.order(:id).map do |g|
        { id: g.id, reference_code: g.reference_code, scope_type: g.scope_type, title: g.title, support_votes_count: g.support_votes_count, oppose_votes_count: g.oppose_votes_count }
      end,
      inter_node_requests: InterNodeRequest.order(:id).map do |r|
        { id: r.id, request_code: r.request_code, requesting_node_code: r.requesting_node_code, need_summary: r.need_summary, state: r.state }
      end,
      node_analytics: analytics,
      federation_telemetry: telemetry
    }
  end
end
