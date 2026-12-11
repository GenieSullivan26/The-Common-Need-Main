# frozen_string_literal: true

module Member
  class CalendarEventsController < ApplicationController
    allow_unauthenticated_access

    def index
      authorize CalendarEvent, :index?
      events = PartnerCalendarMeetingsQuery.new(
        day: params[:day],
        org_slug: params[:org],
        topic: params[:topic],
        keyword: params[:q]
      ).call

      render json: {
        count: events.size,
        events: events.map { |ev| CalendarEventPresenter.new(ev).as_json }
      }
    end

    def rsvp
      event = CalendarEvent.find(params[:id])
      authorize event, :rsvp?
      rsvp = event.event_rsvps.create!(
        user: Current.user,
        attendee_name: params[:attendee_name].presence || Current.user&.name || "Community Neighbor",
        party_size: (params[:party_size] || 1).to_i
      )

      render json: {
        status: "confirmed",
        event_id: event.id,
        checkin_code: rsvp.checkin_code,
        party_size: rsvp.party_size
      }, status: :created
    end
  end
end
