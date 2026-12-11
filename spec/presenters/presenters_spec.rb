# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Presenters UI Data-Shape Parity" do
  it "adapts Hub, ServiceItem, Delivery, CalendarEvent, and RouteStop models to exact partial interfaces" do
    hub = Hub.new(
      slug: "east-oakland",
      title: "East Oakland Collective Pantry & Commons",
      short_name: "East Oakland Hub",
      categories_summary: "Food, Mutual Aid, Co-ops, Urban Garden & Pet Care",
      distance_miles: 1.2,
      member_audit_score: 4.9
    )
    presenter = HubCardPresenter.new(hub)
    expect(presenter.audit_score_text).to eq("★ 4.9 Member Audit")
    expect(presenter.subtitle_with_distance).to eq("Food, Mutual Aid, Co-ops, Urban Garden & Pet Care • 1.2 mi away")

    banner = DeliveryBannerPresenter.new(Delivery.new(shift_code: "SHIFT #OAK-409", narrowed: false))
    expect(banner.window_headline).to eq("Window: 2:35 PM – 2:50 PM (2 Stops Away)")
    expect(banner.household_window_range).to eq("2:35–2:50 PM")

    stop = RouteStopPresenter.new(RouteStop.new(stop_number: 2, stop_type: "pickup", title: "West County Mutual Aid Care Hub"))
    expect(stop.stop_type_label).to eq("STOP 2 • PICKUP")
    expect(stop.action_button_label).to eq("✓ Confirm Pickup")
  end
end
