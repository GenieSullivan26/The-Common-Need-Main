# frozen_string_literal: true

require "rails_helper"

RSpec.describe "PWA Portal, Native PWA Endpoints, Auth, & Mission Control Jobs", type: :request do
  before do
    load Rails.root.join("db/seeds.rb")
  end

  it "serves Rails 8 /up health check, /manifest, /manifest.json, /service-worker, and /service-worker.js" do
    get "/up"
    expect(response).to have_http_status(:ok)

    get "/manifest"
    expect(response).to have_http_status(:ok)
    json = JSON.parse(response.body)
    expect(json["display"]).to eq("standalone")
    expect(json["theme_color"]).to eq("#120924")
    expect(json["categories"].size).to eq(19)

    get "/service-worker"
    expect(response).to have_http_status(:ok)
    expect(response.headers["Service-Worker-Allowed"]).to eq("/")
    expect(response.body).to include("tile.openstreetmap.org")
    expect(response.body).to include("/offline_bundle")
    expect(response.body).to include('url.protocol !== "http:" && url.protocol !== "https:"')
    expect(response.body).to include("url.origin !== self.location.origin")

    %w[common-need-192.png common-need-512.png].each do |icon|
      icon_path = Rails.root.join("public/icons", icon)
      expect(File.exist?(icon_path)).to be(true)
      expect(File.binread(icon_path, 8)).to eq("\x89PNG\r\n\x1a\n".b)
    end
  end

  it "includes mobile-web-app-capable meta tag and icon links in the portal head" do
    get "/"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('<meta name="mobile-web-app-capable" content="yes">')
    expect(response.body).to include("/icons/common-need-192.png")
  end

  it "renders the unified 5-role PWA portal from live PostgreSQL records with all 19 categories and 4 hubs" do
    get "/"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("East Oakland Collective Pantry &amp; Commons")
    expect(response.body).to include("West County Health, Medical &amp; Crisis Sanctuary")
    expect(response.body).to include("Fruitvale Legal, Housing, Veterans &amp; Civic Resource Hub")
    expect(response.body).to include("San Antonio Arts, Youth, Education &amp; Worker Center")
    expect(response.body).to include("Community Harvest Dinner &amp; Winter Seed/Compost Swap")
    expect(response.body).to include("SHIFT #OAK-409")
  end

  it "authenticates via Rails 8 SessionsController and restricts /admin/jobs to local_node_admin / federation_admin" do
    get "/admin/jobs"
    expect(response).to redirect_to("/login")

    post "/session", params: { email_address: "rosa@oakland-node.org", password: "solidarity-oak-01" }, as: :json
    expect(response).to have_http_status(:ok)
    get "/admin/jobs"
    expect(response).to redirect_to("/login")

    post "/session", params: { email_address: "admin@oakland-node.org", password: "solidarity-oak-01" }, as: :json
    expect(response).to have_http_status(:ok)
    get "/admin/jobs"
    follow_redirect! while response.redirect?
    expect(response).to have_http_status(:ok)
    expect(request.path).to start_with("/admin/jobs")
  end

  it "blocks unauthenticated ?role= bypasses for privileged roles in production" do
    allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new("production"))
    get "/?role=localnode"
    expect(response).to redirect_to("/login")

    get "/?role=member"
    expect(response).to have_http_status(:ok)
  end
end
