# frozen_string_literal: true

class PwaPortalController < ApplicationController
  allow_unauthenticated_access only: [:index]
  layout false

  ROLE_ALIASES = {
    "member" => "member",
    "volunteer" => "volunteer",
    "partner" => "nonprofit",
    "nonprofit" => "nonprofit",
    "local_node" => "localnode",
    "localnode" => "localnode",
    "node_admin" => "localnode",
    "federation" => "network",
    "network" => "network",
    "login" => "login",
    "sign_in" => "login"
  }.freeze

  PRIVILEGED_ROLES = %w[volunteer nonprofit localnode network].freeze

  def index
    authorize :portal, :show?

    resolved_role = ROLE_ALIASES[params[:role].to_s.downcase]
    if enforce_production_role_guard?(resolved_role)
      redirect_to "/login", alert: "Please sign in with an authorized account to access this role portal."
      return
    end

    @unified_suite = resolved_role.nil? && demo_or_multi_role_switcher_allowed?
    @active_role = resolved_role || "member"
    @allowed_roles = compute_allowed_roles

    # Live PostgreSQL queries wrapped in presenters producing the exact UI shape
    @hubs = Hub.verified_hubs.for_instance(current_local_node_code).ordered.includes(:service_items).map { |hub| HubCardPresenter.new(hub) }
    @organization_category_pills = CommonNeed::ORGANIZATION_CATEGORY_PILLS
    @organizations = OrganizationsQuery.new(node_code: current_local_node_code).call.map { |hub| OrganizationCardPresenter.new(hub) }
    @active_delivery = Delivery.includes(:route_stops).find_by(batch_code: CommonNeed::DEFAULT_BATCH_CODE) || Delivery.includes(:route_stops).first
    @delivery_banner = DeliveryBannerPresenter.new(@active_delivery)
    @calendar_events = CalendarEvent.ordered.map { |event| CalendarEventPresenter.new(event) }
    @route_stops = (@active_delivery ? @active_delivery.route_stops.order(:stop_number) : RouteStop.order(:stop_number)).map { |stop| RouteStopPresenter.new(stop) }
    @paperwork_templates = CommonNeed::PAPERWORK_TEMPLATES
    @node_analytics = LocalNodeAnalyticsQuery.new.call
    @pending_partners = PartnerOrganization.pending.order(:created_at)
    @open_moderation_flags = ModerationFlag.open_flags.order(:created_at)
    @federated_nodes = FederatedNode.order(:id)
    @inter_node_requests = InterNodeRequest.order(:id)
    @governance_proposals = GovernanceProposal.order(:id)
    @deliveries = Delivery.includes(:volunteer, :care_basket, route_stops: %i[hub partner_organization]).order(id: :desc).limit(15)
    @timebank_shifts = TimebankEntry.includes(:user).order(:id)
    @initial_mesh_state = MeshStateController.build_snapshot
  end

  private

  def enforce_production_role_guard?(resolved_role)
    return false unless defined?(Rails) && Rails.env.production?
    return false unless PRIVILEGED_ROLES.include?(resolved_role)

    !(Current.user&.can_access_pwa_role?(resolved_role))
  end

  def demo_or_multi_role_switcher_allowed?
    return true unless defined?(Rails) && Rails.env.production?

    Current.user.present? && Current.user.allowed_pwa_roles.size > 1
  end

  def compute_allowed_roles
    if Current.user
      Current.user.allowed_pwa_roles
    elsif defined?(Rails) && Rails.env.production?
      ["member"]
    else
      %w[member volunteer nonprofit localnode network]
    end
  end
end
