# frozen_string_literal: true

class RouteStopPresenter
  attr_reader :stop

  def initialize(stop)
    @stop = stop
  end

  def stop_number
    fetch_attr(:stop_number, 1)
  end

  def stop_type_label
    type = fetch_attr(:stop_type, :pickup).to_s.upcase
    "STOP #{stop_number} • #{type}"
  end

  def confirmed?
    if stop.respond_to?(:confirmed?)
      stop.confirmed? || (stop.respond_to?(:completed?) && stop.completed?)
    else
      !!fetch_attr(:confirmed, false)
    end
  end

  def confirmed_badge_text
    fetch_attr(:confirmed_badge_text, "✓ Confirmed 2:12 PM")
  end

  def dropoff?
    fetch_attr(:stop_type, :pickup).to_sym == :dropoff
  end

  def action_button_label
    if dropoff?
      fetch_attr(:button_label, "✓ Confirm Delivery")
    else
      fetch_attr(:button_label, "✓ Confirm Pickup")
    end
  end

  def title
    fetch_attr(:title, "East Oakland Collective Pantry")
  end

  def subtitle_or_handoff
    fetch_attr(:subtitle) || fetch_attr(:handoff_note) || fetch_attr(:address_label, "7800 MacArthur Blvd • 4 Crates Loaded")
  end

  def parcel_summary
    fetch_attr(:parcel_summary, nil)
  end

  def window_recalc_note
    fetch_attr(:window_recalc_note, nil)
  end

  private

  def fetch_attr(key, default = nil)
    if stop.respond_to?(key)
      val = stop.public_send(key)
      val.nil? ? default : val
    elsif stop.is_a?(Hash)
      val = stop.key?(key) ? stop[key] : stop[key.to_s]
      val.nil? ? default : val
    else
      default
    end
  end
end
