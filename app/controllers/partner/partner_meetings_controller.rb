# frozen_string_literal: true

module Partner
  class PartnerMeetingsController < ApplicationController
    def index
      authorize CalendarEvent, :create?
      events = CalendarEvent.ordered.includes(:event_rsvps)
      render json: {
        events: events.map do |ev|
          {
            id: ev.id,
            title: ev.title,
            day: ev.day_label,
            category_chip: ev.category_chip,
            rsvp_count: ev.event_rsvps.sum(:party_size)
          }
        end
      }
    end

    def create
      authorize CalendarEvent, :create?
      hub = Hub.find_by(id: params[:hub_id]) || Hub.verified_hubs.ordered.first
      result = CreatePartnerEventService.new(
        user: Current.user,
        hub: hub,
        params: params.permit(:title, :day, :day_label, :time_label, :category_chip, :location, :description, :accessibility_badge, :org_slug, :topic_key, :available_slots, :latitude, :longitude)
      ).call

      if result.success?
        ev = result.calendar_event
        SolidarityMeshChannel.broadcast_event_updated(ev, action: "created")
        render json: {
          status: "published",
          id: ev.id,
          title: ev.title,
          day: ev.day_label,
          category_chip: ev.category_chip,
          location: ev.location,
          zero_means_testing: true
        }, status: :created
      else
        render json: { error: result.error }, status: :unprocessable_entity
      end
    end

    def destroy
      ev = CalendarEvent.find(params[:id])
      authorize ev, :destroy?
      SolidarityMeshChannel.broadcast_event_updated(ev, action: "deleted")
      ev.destroy!
      render json: { status: "deleted", id: ev.id }
    end
  end
end
