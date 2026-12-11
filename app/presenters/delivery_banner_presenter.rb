# frozen_string_literal: true

class DeliveryBannerPresenter
  attr_reader :delivery

  def initialize(delivery = nil)
    @delivery = delivery
  end

  def shift_code
    fetch_attr(:shift_code, "SHIFT #OAK-409")
  end

  def narrowed?
    !!fetch_attr(:narrowed, false)
  end

  def window_headline
    if narrowed?
      fetch_attr(:window_headline, "Window: 2:38 PM – 2:45 PM (You Are Next!)")
    else
      fetch_attr(:window_headline, "Window: 2:35 PM – 2:50 PM (2 Stops Away)")
    end
  end

  def expanded_window_title
    if narrowed?
      fetch_attr(:expanded_window_title, "Next Stop! Arriving 2:38 PM – 2:45 PM")
    else
      fetch_attr(:expanded_window_title, "Arriving Today, 2:35 PM – 2:50 PM")
    end
  end

  def expanded_stops_away
    if narrowed?
      fetch_attr(:expanded_stops_away, "● Volunteer Marcus just completed Stop #2 — heading to your block now!")
    else
      fetch_attr(:expanded_stops_away, "● Your household is 2 stops away (Stop #3 of 4 on Volunteer Marcus's route)")
    end
  end

  def handoff_note
    fetch_attr(:handoff_instructions) || fetch_attr(:handoff_note, "Handoff: Walk up 4 porch steps & wait 60s")
  end

  def household_window_range
    narrowed? ? "2:38–2:45 PM" : "2:35–2:50 PM"
  end

  def expanded_by_default?
    !!fetch_attr(:expanded, false)
  end

  private

  def fetch_attr(key, default = nil)
    return default unless delivery

    if delivery.respond_to?(key)
      val = delivery.public_send(key)
      val.nil? ? default : val
    elsif delivery.is_a?(Hash)
      val = delivery.key?(key) ? delivery[key] : delivery[key.to_s]
      val.nil? ? default : val
    else
      default
    end
  end
end
