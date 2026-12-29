# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Member Organizations Directory & Ratings API", type: :request do
  before do
    load Rails.root.join("db/seeds.rb")
  end

  it "returns verified collectives scoped to the member instance with all 24 categories" do
    other_org = PartnerOrganization.create!(
      name: "Berkeley Mutual Aid Collective",
      ein_number: "94-9901234",
      hub_address: "2100 Shattuck Ave, Berkeley, CA",
      collective_charter_accepted: true,
      verification_status: :verified,
      node_code: "#BER-04"
    )
    Hub.create!(
      partner_organization: other_org,
      slug: "berkeley-test-collective",
      title: "Berkeley Mutual Aid Collective",
      short_name: "Berkeley Collective",
      node_code: "#BER-04",
      verification_status: "verified",
      category_keys: %w[mutual_aid political_education],
      distance_miles: 4.2,
      display_order: 20
    )

    get "/member/organizations", as: :json
    expect(response).to have_http_status(:ok)
    body = JSON.parse(response.body)

    expect(body["node_code"]).to eq("#OAK-01")
    expect(body["categories"].size).to eq(24)
    category_keys = body["categories"].map { |c| c["key"] }
    expect(category_keys).to include("political_education", "advocacy", "social_justice", "labor", "faith")

    slugs = body["organizations"].map { |o| o["slug"] }
    expect(slugs).to include(
      "east-oakland",
      "west-county",
      "fruitvale",
      "san-antonio",
      "east-bay-pop-ed",
      "oakland-labor-advocacy",
      "interfaith-sanctuary"
    )
    expect(slugs).not_to include("fruitvale-senior-lunch")
    expect(slugs).not_to include("berkeley-test-collective")

    get "/member/organizations", params: { node_code: "#BER-04" }, as: :json
    expect(response).to have_http_status(:ok)
    ber_slugs = JSON.parse(response.body)["organizations"].map { |o| o["slug"] }
    expect(ber_slugs).to eq(["berkeley-test-collective"])
  end

  it "filters collectives by each of the 5 new categories and searches across names, offerings, and events" do
    {
      "political_education" => "east-bay-pop-ed",
      "advocacy" => "fruitvale",
      "social_justice" => "east-oakland",
      "labor" => "oakland-labor-advocacy",
      "faith" => "interfaith-sanctuary"
    }.each do |category, expected_slug|
      get "/member/organizations", params: { category: category }, as: :json
      expect(response).to have_http_status(:ok)
      slugs = JSON.parse(response.body)["organizations"].map { |o| o["slug"] }
      expect(slugs).to include(expected_slug)
    end

    get "/member/organizations", params: { q: "tenants union" }, as: :json
    expect(JSON.parse(response.body)["organizations"].map { |o| o["slug"] }).to include("oakland-labor-advocacy")

    get "/member/organizations", params: { q: "sourdough" }, as: :json
    expect(JSON.parse(response.body)["organizations"].map { |o| o["slug"] }).to include("east-oakland")

    get "/member/organizations", params: { q: "vigil" }, as: :json
    expect(JSON.parse(response.body)["organizations"].map { |o| o["slug"] }).to include("interfaith-sanctuary")
  end

  it "returns full collective details including goods/services, community services, events, and reviews" do
    get "/member/organizations/east-bay-pop-ed", as: :json
    expect(response).to have_http_status(:ok)
    org = JSON.parse(response.body)["organization"]

    expect(org["slug"]).to eq("east-bay-pop-ed")
    expect(org["governance_model"]).to be_present
    expect(org["hours_summary"]).to be_present
    expect(org["goods_and_services"]).not_to be_empty
    expect(org["community_services"]).not_to be_empty
    expect(org["events"]).not_to be_empty
    expect(org["recent_ratings"]).not_to be_empty
  end

  it "records anonymous ratings, updates signed-in user ratings without duplicates, and rejects invalid scores" do
    hub = Hub.find_by!(slug: "interfaith-sanctuary")
    initial_count = hub.ratings_count

    post "/member/organizations/#{hub.slug}/rate", params: {
      score: 4,
      reviewer_alias: "Amina K.",
      tags: ["Welcoming & Respectful", "Accessible Space"],
      comment: "Warm evening supper and deeply respectful volunteers."
    }, as: :json

    expect(response).to have_http_status(:created)
    body = JSON.parse(response.body)
    expect(body["status"]).to eq("recorded")
    expect(hub.reload.ratings_count).to eq(initial_count + 1)
    expect(body.dig("organization", "recent_ratings").map { |r| r["reviewer_alias"] }).to include("Amina K.")

    post "/session", params: { email_address: "rosa@oakland-node.org", password: "solidarity-oak-01" }, as: :json
    expect(response).to have_http_status(:ok)

    post "/member/organizations/#{hub.slug}/rate", params: {
      score: 3,
      comment: "First rating from Rosa."
    }, as: :json
    expect(response).to have_http_status(:created)
    count_after_first = hub.reload.ratings_count

    post "/member/organizations/#{hub.slug}/rate", params: {
      score: 5,
      comment: "Updated rating after attending Sunday supper."
    }, as: :json
    expect(response).to have_http_status(:created)
    expect(hub.reload.ratings_count).to eq(count_after_first)
    expect(hub.organization_ratings.find_by!(user: User.find_by!(email_address: "rosa@oakland-node.org")).score).to eq(5)

    post "/member/organizations/#{hub.slug}/rate", params: { score: 0 }, as: :json
    expect(response).to have_http_status(:unprocessable_entity)

    post "/member/organizations/#{hub.slug}/rate", params: { score: 6 }, as: :json
    expect(response).to have_http_status(:unprocessable_entity)
  end
end
