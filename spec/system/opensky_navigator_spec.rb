# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Opensky App-Scoped Navigator", type: :request do
  before do
    load Rails.root.join("db/seeds.rb")
  end

  it "renders the Opensky Navigator Console inside Member Tab 5 with preserved paperwork panel" do
    get "/"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('id="opensky-subtab-agent"')
    expect(response.body).to include('id="opensky-subtab-workflows"')
    expect(response.body).to include('id="opensky-subtab-settings"')
    expect(response.body).to include('id="opensky-voice-btn"')
    expect(response.body).not_to include('id="opensky-numbers-btn"')
    expect(response.body).not_to include("Show Numbers")
    expect(response.body).to include('id="opensky-trace-list"')
    expect(response.body).to include('id="member-paperwork-task-panel"')
    expect(response.body).to include('id="member-gemini-context-box"')
    expect(response.body).to include('id="local-ai-user-input"')
  end

  it "mounts the persistent Member-scoped Opensky visual overlay and topbar button without numbered controls" do
    get "/member"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('id="member-opensky-toggle-btn"')
    expect(response.body).to include('id="opensky-app-overlay" data-opensky-ui="true"')
    expect(response.body).not_to include('id="opensky-numbers-layer"')
    expect(response.body).not_to include('id="opensky-float-numbers-btn"')
    expect(response.body).to include("expand delivery updates")
    expect(response.body).to include('id="opensky-highlight-box"')
    expect(response.body).to include('id="opensky-virtual-pointer"')
    expect(response.body).to include('id="opensky-label-banner"')
    expect(response.body).to include('id="opensky-floating-wrap"')
  end

  it "enforces Member-only scoping, plain-language control, loopback-only LLM guardrails, and zero external cloud endpoints" do
    get "/"
    expect(response.body).to include("window.CommonNeedOpensky")
    expect(response.body).to include("getElementById('role-view-member')")
    expect(response.body).to include('[data-opensky-ui="true"]')
    expect(response.body).to include("127.0.0.1")
    expect(response.body).to include("localhost")
    expect(response.body).to include("getLiveMemberSnapshot")
    expect(response.body).to include("answerDirectQuestion")
    expect(response.body).to include("stripConversationalPrefix")
    expect(response.body).to include("STOPWORDS")
    expect(response.body).to include("toggle_delivery_updates")
    expect(response.body).to include("simulate_delivery_stop")
    expect(response.body).to include("switch_org_modal_tab")
    expect(response.body).to include("browse_collective_items")
    expect(response.body).to include("close_paperwork")
    expect(response.body).to include("toggle_nav_menu")
    expect(response.body).to include("performDomToggleCheckbox")
    expect(response.body).not_to include("toggleNumbersOverlay")
    expect(response.body).not_to include("api.openai.com")
    expect(response.body).not_to include("api.anthropic.com")
    expect(response.body).not_to include("generativelanguage.googleapis.com")
  end

  it "preserves Member dropdown order, clean topbar, and Common Need branding" do
    get "/"
    dropdown_html = response.body[/id="member-nav-dropdown".*?id="member-dropdown-signout-btn"/m]
    expect(dropdown_html).to be_present
    ordered = [
      'id="m-nav-5"', "<span>Navigator</span>",
      'id="m-nav-1"', "<span>Free Store</span>",
      'id="m-nav-2"', 'id="nav-basket-label">Basket (2)</span>',
      'id="m-nav-3"', "<span>Collectives</span>",
      'id="m-nav-6"', "<span>Calendar</span>",
      'id="m-nav-4"', "<span>Votes</span>"
    ]
    indices = ordered.map { |m| dropdown_html.index(m) }
    expect(indices).to all(be_present)
    expect(indices).to eq(indices.sort)
    expect(response.body).not_to include("width:13px; background:rgba(244,247,232,0.85)")
  end
end
