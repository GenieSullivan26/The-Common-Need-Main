# frozen_string_literal: true

module Member
  class OrganizationsController < ApplicationController
    allow_unauthenticated_access

    def index
      authorize Hub, :index?
      node_code = params[:node_code].presence || current_local_node_code
      orgs = OrganizationsQuery.new(
        node_code: node_code,
        category_key: params[:category],
        search_text: params[:q],
        sort: params[:sort]
      ).call

      render json: {
        node_code: node_code,
        categories: CommonNeed::ORGANIZATION_CATEGORY_PILLS,
        count: orgs.size,
        organizations: orgs.map { |hub| OrganizationCardPresenter.new(hub).as_json }
      }
    end

    def show
      hub = find_organization_hub
      authorize hub, :show?

      render json: {
        organization: OrganizationCardPresenter.new(hub).as_json
      }
    end

    def rate
      hub = find_organization_hub
      authorize hub, :rate?

      rating = build_rating_record(hub)
      rating.assign_attributes(
        score: params[:score],
        comment: params[:comment],
        tags: sanitized_tags,
        reviewer_alias: resolved_reviewer_alias,
        node_code: hub.node_code
      )

      if rating.save
        hub.reload
        SolidarityMeshChannel.broadcast_organization_rated(hub, rating, node_code: hub.node_code)
        render json: {
          status: "recorded",
          organization: OrganizationCardPresenter.new(hub).as_json,
          rating: rating.as_directory_json
        }, status: :created
      else
        render json: { errors: rating.errors.full_messages }, status: :unprocessable_entity
      end
    end

    private

    def find_organization_hub
      scope = Hub.verified_hubs.includes(:partner_organization, :service_items, :calendar_events, :organization_ratings)
      identifier = params[:id].to_s
      if identifier.match?(/\A\d+\z/)
        scope.find(identifier)
      else
        scope.find_by!(slug: identifier)
      end
    end

    def build_rating_record(hub)
      if Current.user
        OrganizationRating.find_or_initialize_by(hub: hub, user: Current.user)
      else
        hub.organization_ratings.build
      end
    end

    def sanitized_tags
      Array(params[:tags]).map { |tag| tag.to_s.strip }.reject(&:blank?).uniq.first(5)
    end

    def resolved_reviewer_alias
      params[:reviewer_alias].to_s.strip.presence || Current.user&.name || "Community Neighbor"
    end
  end
end
