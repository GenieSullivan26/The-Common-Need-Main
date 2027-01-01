# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Kin App-Scoped Navigator", type: :request do
  before do
    load Rails.root.join("db/seeds.rb")
  end

  it "renders cleaned Navigator Console with Kin/New Convo/Kin Routines/Files/History/Settings tabs" do
    get "/"
    expect(response).to have_http_status(:ok)

    subtab_bar = response.body[%r{id="kin-subtab-bar".*?</div>\s*<!-- SUB-VIEW 1}m]
    expect(subtab_bar).to be_present
    ordered_tabs = [
      'id="kin-subtab-agent"',
      'id="kin-subtab-new-convo"',
      'id="kin-subtab-workflows"',
      'id="kin-subtab-files"',
      'id="kin-subtab-history"',
      'id="kin-subtab-settings"'
    ]
    tab_indices = ordered_tabs.map { |id| subtab_bar.index(id) }
    expect(tab_indices).to all(be_present)
    expect(tab_indices).to eq(tab_indices.sort)
    expect(subtab_bar).to match(%r{id="kin-subtab-agent"[^>]*>\s*Kin\s*</button>}m)
    expect(subtab_bar).to match(%r{id="kin-subtab-new-convo"[^>]*>\s*New Convo\s*</button>}m)
    expect(subtab_bar).to match(%r{id="kin-subtab-workflows"[^>]*>\s*Kin Routines\s*</button>}m)
    expect(subtab_bar).to match(%r{id="kin-subtab-files"[^>]*>\s*Files\s*</button>}m)
    expect(subtab_bar).to match(%r{id="kin-subtab-history"[^>]*>\s*History\s*</button>}m)
    expect(subtab_bar).to match(%r{id="kin-subtab-settings"[^>]*>\s*Settings\s*</button>}m)
    expect(response.body).not_to include('id="kin-new-session-btn"')
    expect(response.body).not_to include("New Navigator Session")

    expect(response.body).to include('id="kin-panel-new-convo"')
    expect(response.body).to include('id="kin-start-new-convo-btn"')
    expect(response.body).to include('id="kin-panel-files"')
    expect(response.body).to include('id="kin-files-panel-input"')
    expect(response.body).to include('id="kin-files-dropzone"')
    expect(response.body).to include('id="kin-files-search"')
    expect(response.body).to include('id="kin-files-list"')
    expect(response.body).to include('id="kin-clear-files-btn"')
    expect(response.body).to include("Record New Kin Routine")
    expect(response.body).to include('id="kin-panel-history"')
    expect(response.body).to include('id="kin-history-search"')
    expect(response.body).to include('id="kin-history-list"')
    expect(response.body).to include('id="kin-privacy-stats"')
    expect(response.body).to include('id="kin-trace-list"')
    expect(response.body).to include('id="member-paperwork-task-panel"')
    expect(response.body).to include('id="member-gemini-context-box"')
    expect(response.body).to include('id="local-ai-user-input"')
    expect(response.body).to include('placeholder="Ask Kin anything, or tell me what you need..."')

    expect(response.body).not_to include('id="kin-mode-pill"')
    expect(response.body).not_to include("Never touches your device")
    expect(response.body).not_to include('id="navigator-live-catalog-badge"')
    expect(response.body).not_to include("Synced with")
    expect(response.body).not_to include("kin-chip-grid")
    expect(response.body).not_to include("Ctrl+Space anywhere")
    expect(response.body).not_to include('id="kin-numbers-btn"')
    expect(response.body).not_to include("Show Numbers")
  end

  it "removes Kin and New Session buttons from topbar and mounts unified fixed-bottom bar with file context tray" do
    get "/member"
    expect(response).to have_http_status(:ok)

    topbar = response.body[%r{id="member-gemini-topbar".*?</div>\s*</div>}m]
    expect(topbar).to be_present
    expect(topbar).not_to include("New Navigator Session")
    expect(topbar).not_to include('id="member-kin-toggle-btn"')
    expect(response.body).not_to include('id="member-kin-toggle-btn"')

    expect(response.body).to include('id="kin-app-overlay" data-kin-ui="true"')
    expect(response.body).to include('id="kin-floating-wrap" class="kin-floating-wrap"')
    expect(response.body).to include('id="kin-add-context-btn"')
    expect(response.body).to include('id="kin-context-tray"')
    expect(response.body).to include('id="kin-context-file-input"')
    expect(response.body).to include('id="kin-attached-files-bar"')
    expect(response.body).to include('id="kin-voice-btn"')
    expect(response.body).not_to include('id="kin-numbers-layer"')
    expect(response.body).not_to include('id="kin-float-numbers-btn"')
    expect(response.body).to include("expand delivery updates")
    expect(response.body).to include('id="kin-highlight-box"')
    expect(response.body).to include('id="kin-virtual-pointer"')
    expect(response.body).to include('id="kin-label-banner"')
  end

  it "enforces Member-only scoping, device-only history/context keys, plain-language control, and zero external endpoints" do
    get "/"
    expect(response.body).to include("window.CommonNeedKin")
    expect(response.body).to include("systemPrompt: KIN_SYSTEM_PROMPT")
    expect(response.body).to include("the member-only community guide for the Common Need Navigator PWA")
    expect(response.body).to include("reliable, warm neighbor on the block")
    expect(response.body).to include("Want me to go ahead and do this?")
    expect(response.body).to include("cn_kin_local_history_v1")
    expect(response.body).to include("cn_kin_local_context_v1")
    expect(response.body).to include("pendingContextFiles")
    expect(response.body).to include("renderFilesPanel")
    expect(response.body).to include("renderNewConvoPanel")
    expect(response.body).to include("handleFilesPanelInput")
    expect(response.body).to include("stageSavedContextFile")
    expect(response.body).to include("unstagePendingContextFile")
    expect(response.body).to include("startFreshConvo")
    expect(response.body).to include("getElementById('role-view-member')")
    expect(response.body).to include('[data-kin-ui="true"]')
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
    expect(response.body).to include("aiMode: 'local_only'")
    expect(response.body).to include('id="kin-ai-mode-badge" class="kin-engine-badge">NO CLOUD</span>')
    expect(response.body).not_to include("api.anthropic.com")
    expect(response.body).not_to match(/sk-or-[a-zA-Z0-9_-]{8,}/)
    expect(response.body).not_to match(/sk-proj-[a-zA-Z0-9_-]{8,}/)
    expect(response.body).not_to match(/AIzaSy[a-zA-Z0-9_-]{8,}/)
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

  it "uses warm plain-language copy across the Member PWA without removed technical jargon" do
    get "/"
    expect(response).to have_http_status(:ok)

    member_modals_and_view = [
      response.body[/id="pwa-profile-modal".*?id="role-view-volunteer"/m],
      response.body[%r{id="kin-app-overlay".*?</section>}m]
    ].compact.join("\n")

    expect(member_modals_and_view).to include("Your Care Basket")
    expect(member_modals_and_view).to include("Request Free Volunteer Delivery")
    expect(member_modals_and_view).to include("Ask Before Acting")
    expect(member_modals_and_view).to include("Your Private Files")
    expect(member_modals_and_view).to include("Fill Out Benefits &amp; Aid Forms")
      .or include("Fill Out Benefits & Aid Forms")

    member_only_html = response.body[/id="pwa-profile-modal".*?id="role-view-volunteer"/m]
    expect(member_only_html).to be_present
    expect(member_only_html).not_to include("WEB SPEECH API")
    expect(member_only_html).not_to include("LOOPBACK ONLY")
    expect(member_only_html).not_to include("LOW-DATA DYNAMIC WINDOW")
    expect(member_only_html).not_to include("ZERO MEANS-TEST")
  end

  it "adds opt-in Your Own Cloud AI with OpenRouter PKCE, no-telemetry defaults, and BYOK fallback" do
    get "/"
    expect(response).to have_http_status(:ok)

    expect(response.body).to include("Your Own Cloud AI (Optional)")
    expect(response.body).to include("Sign in with OpenRouter")
    expect(response.body).to include("openrouter/free")
    expect(response.body).to include("Block AI Telemetry &amp; Training (Recommended)")
    expect(response.body).to include("Or paste your own API key")
    expect(response.body).to include("Save Key Locally")
    expect(response.body).to include("Forget Key")
    expect(response.body).to include("Disconnect Cloud AI")

    expect(response.body).to include("kin_cloud_api_key")
    expect(response.body).to include("https://openrouter.ai/auth")
    expect(response.body).to include("https://openrouter.ai/api/v1/auth/keys")
    expect(response.body).to include("https://openrouter.ai/api/v1/chat/completions")
    expect(response.body).to include("data_collection: 'deny'")
    fallback_copy = "No private free cloud spot is open right now—want to switch back to " \
                    "Built-In offline mode, or allow standard free models in Settings?"
    expect(response.body).to include(fallback_copy)
    expect(response.body).to include('id="kin-cloud-active-model-pill"')
    expect(response.body).to include("normalizeAiAction")
    expect(response.body).to include("looksLikeRawJsonPayload")
    expect(response.body).to include("sanitizeKinDisplayText")
    expect(response.body).to include("synthesizeCloudReply")
  end
end
