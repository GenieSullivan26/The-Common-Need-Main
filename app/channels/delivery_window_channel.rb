# frozen_string_literal: true

class DeliveryWindowChannel < ApplicationCable::Channel
  def subscribed
    shift_code = params[:shift_code].to_s.strip
    shift_code = "OAK-409" if shift_code.empty?
    stream_from self.class.stream_name_for(shift_code)
  end

  def self.stream_name_for(shift_code)
    "delivery_window:#{shift_code}"
  end

  def self.broadcast_window_update(shift_code: "OAK-409", stop_number: 2, narrowed: true)
    payload = if narrowed
                {
                  shift_code: "SHIFT ##{shift_code}",
                  stop_number: stop_number.to_i,
                  narrowed: true,
                  window_headline: "Window: 2:38 PM – 2:45 PM (You Are Next!)",
                  expanded_window_title: "Next Stop! Arriving 2:38 PM – 2:45 PM",
                  expanded_stops_away: "● Volunteer Marcus just completed Stop #2 — heading to your block now!",
                  narrowed_window: "2:38–2:45 PM",
                  milestone_step: 3
                }
              else
                {
                  shift_code: "SHIFT ##{shift_code}",
                  stop_number: stop_number.to_i,
                  narrowed: false,
                  window_headline: "Window: 2:35 PM – 2:50 PM (2 Stops Away)",
                  expanded_window_title: "Arriving Today, 2:35 PM – 2:50 PM",
                  expanded_stops_away: "● Your household is 2 stops away (Stop #3 of 4 on Volunteer Marcus's route)",
                  narrowed_window: "2:35–2:50 PM",
                  milestone_step: 2
                }
              end

    if defined?(ActionCable) && ActionCable.respond_to?(:server) && ActionCable.server
      ActionCable.server.broadcast(stream_name_for(shift_code), payload)
    end

    payload
  end
end
