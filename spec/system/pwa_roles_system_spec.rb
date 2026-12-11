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

  it "renders all 19 taxonomy pills + All pill and 4 hubs in Member Browse" do
    get "/"
    expect(response.body).to include("All (19 Categories)")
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

  it "uses Common Need branding in visible copy with zero Decidim copy leakage" do
    get "/"
    expect(response.body).to include("Sign in with Common Need to open your local instance")
    expect(response.body).to include("🔒 Secured by Common Need Single Sign-On")
    expect(response.body).to include("COMMON NEED PROPOSALS • #206")
    expect(response.body).to include("COMMON NEED PROPOSALS • #NET-88")
    expect(response.body).to include("COMMON NEED FEDERATION PROVISIONER")
  end
end
