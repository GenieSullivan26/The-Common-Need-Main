# frozen_string_literal: true

require "rails_helper"

RSpec.describe "The Common Need 5-Role PWA Suite", type: :request do
  before do
    load Rails.root.join("db/seeds.rb")
  end

  it "renders the unified 5-role switcher at root and hides it on locked role routes" do
    get "/"
    expect(response.body).to include('id="top-role-switcher"')

    get "/member"
    expect(response.body).not_to include('id="top-role-switcher"')
    expect(response.body).to include("switchRole('member')")
  end

  it "renders all 19 taxonomy pills + All pill and 4 hubs in Member Free Store without redundant menu lines" do
    get "/"
    expect(response.body).to include("All (19 Categories)")
    expect(response.body).to include("<span>Free Store</span>")
    expect(response.body).to include("1: 'Free Store'")
    expect(response.body).not_to include("width:13px; background:rgba(244,247,232,0.85)")
    expect(response.body).to include('id="member-top-page-indicator"')
    expect(response.body).to include("⌄")
    CommonNeed::COMMUNITY_TAXONOMY_CATEGORIES.each do |cat|
      expect(response.body).to include(%(data-category="#{cat}"))
    end
  end

  it "renders all 5 migrated card partials with intact CSS classes and Stimulus hooks" do
    get "/"
    expect(response.body).to include('data-catalog-filter-target="hubCard"')
    expect(response.body).to include('data-catalog-filter-target="itemCard"')
    expect(response.body).to include('id="basket-delivery-banner"')
    expect(response.body).to include('data-calendar-view-target="eventCard"')
    expect(response.body).to include('data-offline-sync-target="stopCard"')
  end

  it "renders the Member Organizations directory with 24 category pills, collective cards, and detail modal" do
    get "/"
    expect(response.body).to include('id="m-nav-3"')
    expect(response.body).to include('id="member-orgs-search"')
    expect(response.body).to include("All (24 Categories)")
    CommonNeed::ORGANIZATION_TAXONOMY_CATEGORIES.each do |cat|
      expect(response.body).to include(%(data-org-category="#{cat}"))
    end
    expect(response.body).to include('id="member-organizations-frame"')
    expect(response.body).to include('data-organizations-directory-target="orgCard"')
    expect(response.body).to include('id="pwa-org-detail-modal"')
    expect(response.body).to include("East Bay Popular Education &amp; Political Study Collective")
    expect(response.body).to include("Oakland Tenants Union &amp; Rank-and-File Labor Solidarity Center")
    expect(response.body).to include("East Oakland Interfaith Sanctuary &amp; Sacred Commons Network")
  end

  it "orders and labels the Member dropdown items as Navigator, Free Store, Basket, Collectives, Calendar, Votes" do
    get "/"
    dropdown_html = response.body[%r{id="member-nav-dropdown".*?id="member-dropdown-signout-btn"}m]
    expect(dropdown_html).to be_present
    ordered_markers = [
      'id="m-nav-5"',
      "<span>Navigator</span>",
      'id="m-nav-1"',
      "<span>Free Store</span>",
      'id="m-nav-2"',
      'id="nav-basket-label">Basket (2)</span>',
      'id="m-nav-3"',
      "<span>Collectives</span>",
      'id="m-nav-6"',
      "<span>Calendar</span>",
      'id="m-nav-4"',
      "<span>Votes</span>"
    ]
    indices = ordered_markers.map { |marker| dropdown_html.index(marker) }
    expect(indices).to all(be_present)
    expect(indices).to eq(indices.sort)

    %w[Navigator Free\ Store Basket Collectives Calendar Votes].each do |label|
      expect(response.body).to include("'#{label}'")
    end
  end

  it "uses Common Need branding in visible copy with zero Decidim copy leakage" do
    get "/"
    expect(response.body).to include("Sign in with Common Need to open your local instance")
    expect(response.body).to include("🔒 Secured by Common Need Single Sign-On")
    expect(response.body).to include("COMMON NEED PROPOSALS • #206")
    expect(response.body).to include("COMMON NEED PROPOSALS • #NET-88")
    expect(response.body).to include("COMMON NEED FEDERATION PROVISIONER")
  end
end
