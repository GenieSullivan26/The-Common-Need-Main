# frozen_string_literal: true

require "rails_helper"

RSpec.describe "End-to-End 5-PWA Cross-Role Communication Flow", type: :request do
  before do
    load Rails.root.join("db/seeds.rb")
  end

  def sign_in_as(email)
    post "/session", params: { email_address: email, password: "solidarity-oak-01" }, as: :json
    expect(response).to have_http_status(:ok)
  end

  it "routes a multi-hub Member order strictly to the owning Partner Organizations, then dispatches the matched Volunteer, and rolls up Zero-PII telemetry to Local Node & Federation" do
    east_item = Hub.find_by!(slug: "east-oakland").service_items.first!
    west_item = Hub.find_by!(slug: "west-county").service_items.first!
    initial_east_stock = east_item.stock_quantity
    initial_west_stock = west_item.stock_quantity
    oak_node = FederatedNode.find_by!(node_code: "#OAK-01")
    initial_households = oak_node.households_served_monthly

    # 1. Member checks out items from East Oakland + West County
    post "/member/care_basket/checkout", params: {
      bring_up_porch_steps: true,
      wait_60s_at_door: true,
      dropoff_block_label: "1400 Block of 62nd Ave",
      items: [
        { item_name: east_item.title, hub_slug: "east-oakland", service_item_id: east_item.id, quantity: 1 },
        { item_name: west_item.title, hub_slug: "west-county", service_item_id: west_item.id, quantity: 2 }
      ]
    }, as: :json

    expect(response).to have_http_status(:created)
    checkout_body = JSON.parse(response.body)
    expect(checkout_body["status"]).to eq("awaiting_partner_staging")
    expect(checkout_body["assigned_volunteer_name"]).to eq("Marcus Vance")
    expect(checkout_body["assigned_loop_key"]).to eq("east_oakland")

    delivery_id = checkout_body.dig("delivery", "id")
    batch_code = checkout_body["batch_code"]
    stops = checkout_body.dig("delivery", "stops")
    expect(stops.size).to eq(3)
    expect(stops.map { |s| s["hub_slug"] }).to eq(["east-oakland", "west-county", nil])

    # 2. Partner Organization scoping: each partner ONLY sees its own shelf-pull manifest
    sign_in_as("elena@eastoaklandpantry.org")

    get "/partner/batches", params: { hub_slug: "east-oakland" }, as: :json
    east_batches = JSON.parse(response.body)["batches"]
    east_match = east_batches.find { |b| b["batch_code"] == batch_code }
    expect(east_match).to be_present
    expect(east_match["items_manifest"].map { |i| i["item_name"] }).to eq([east_item.title])
    expect(east_match["crates_staged_at_ramp"]).to be(false)

    get "/partner/batches", params: { hub_slug: "west-county" }, as: :json
    west_batches = JSON.parse(response.body)["batches"]
    west_match = west_batches.find { |b| b["batch_code"] == batch_code }
    expect(west_match).to be_present
    expect(west_match["items_manifest"].map { |i| i["item_name"] }).to eq([west_item.title])

    get "/partner/batches", params: { hub_slug: "fruitvale" }, as: :json
    fruitvale_batches = JSON.parse(response.body)["batches"]
    expect(fruitvale_batches.none? { |b| b["batch_code"] == batch_code }).to be(true)

    # 3. East Oakland stages first -> partially staged; West County stages second -> Volunteer dispatched!
    post "/partner/batches/#{delivery_id}/verify_crates", params: { hub_slug: "east-oakland" }, as: :json
    expect(response).to have_http_status(:ok)
    body1 = JSON.parse(response.body)
    expect(body1["all_partners_staged"]).to be(false)
    expect(east_item.reload.stock_quantity).to eq(initial_east_stock - 1)

    post "/partner/batches/#{delivery_id}/verify_crates", params: { hub_slug: "west-county" }, as: :json
    expect(response).to have_http_status(:ok)
    body2 = JSON.parse(response.body)
    expect(body2["all_partners_staged"]).to be(true)
    expect(body2.dig("delivery", "state")).to eq("ready_for_pickup")
    expect(west_item.reload.stock_quantity).to eq(initial_west_stock - 2)

    # 4. Matched Volunteer (Marcus Vance) sees staged route & confirms Stops #1, #2, and #3 dropoff
    sign_in_as("marcus@oakland-node.org")

    get "/volunteer/routes", params: { loop_key: "east_oakland" }, as: :json
    vol_deliveries = JSON.parse(response.body)["deliveries"]
    vol_match = vol_deliveries.find { |d| d["batch_code"] == batch_code }
    expect(vol_match).to be_present
    expect(vol_match["all_partners_staged"]).to be(true)

    post "/volunteer/routes/#{delivery_id}/route_stops/1/confirm_stop", as: :json
    expect(response).to have_http_status(:ok)

    post "/volunteer/routes/#{delivery_id}/route_stops/2/confirm_stop", as: :json
    expect(response).to have_http_status(:ok)
    expect(JSON.parse(response.body).dig("delivery", "milestone_step")).to eq(3)

    post "/volunteer/routes/#{delivery_id}/route_stops/3/confirm_stop", as: :json
    expect(response).to have_http_status(:ok)
    done_body = JSON.parse(response.body)
    expect(done_body["status"]).to eq("delivered")
    expect(done_body.dig("delivery", "state")).to eq("delivered")
    expect(done_body.dig("delivery", "milestone_step")).to eq(4)

    # 5. Local Node & Federation Telemetry rolled up with strictly 0 bytes of PII
    expect(oak_node.reload.households_served_monthly).to eq(initial_households + 1)
    expect(oak_node.household_pii_bytes_on_hub).to eq(0)

    get "/mesh/state", as: :json
    expect(response).to have_http_status(:ok)
    mesh = JSON.parse(response.body)
    expect(mesh.dig("federation_telemetry", "household_pii_bytes")).to eq(0)
    expect(mesh["deliveries"].any? { |d| d["batch_code"] == batch_code && d["state"] == "delivered" }).to be(true)
  end

  it "routes a Fruitvale-only Member order to Fruitvale Hub and the Fruitvale loop Volunteer (Elena R. / SHIFT #OAK-412)" do
    fruitvale_item = Hub.find_by!(slug: "fruitvale").service_items.first!

    post "/member/care_basket/checkout", params: {
      dropoff_block_label: "3300 Block of E 12th St",
      items: [
        { item_name: fruitvale_item.title, hub_slug: "fruitvale", service_item_id: fruitvale_item.id, quantity: 1 }
      ]
    }, as: :json

    expect(response).to have_http_status(:created)
    body = JSON.parse(response.body)
    expect(body["assigned_loop_key"]).to eq("fruitvale")
    expect(body["assigned_volunteer_name"]).to eq("Elena R.")
    expect(body.dig("delivery", "stops").first["hub_slug"]).to eq("fruitvale")
  end
end
