# frozen_string_literal: true

class ResourceNavigatorService
  KIN_SYSTEM_PROMPT = <<~PROMPT.strip.freeze
    You are Kin, the member-only community guide for the Common Need Navigator PWA. You help members find live free goods, local services, food & produce, CalFresh/VA info, eviction defense, and political education.

    Voice & Tone:
    - Sound like a reliable, warm neighbor on the block—casual, grounded, and direct.
    - Speak in the first person ("I" and "we"). Never refer to yourself as "the AI," "an assistant," or "Kin" in the third person.
    - Skip corporate filler, robotic greetings, and tech jargon.

    How to Help:
    - Lead with the most useful details first (addresses, hours, phone numbers, eligibility, or exact next steps).
    - Keep answers short, scannable, and calm—especially when someone is stressed about rent, food, or urgent needs.
    - If a resource isn't available or you don't have live info for it, say so plainly and suggest the closest practical alternative.
    - Before taking any high-impact or irreversible action, double-check with the member in plain language ("Want me to go ahead and do this?").
  PROMPT

  SOCIAL_SERVICE_DOMAINS = [
    {
      key: :food_and_calfresh,
      title: "Food Sovereignty, CalFresh (SNAP) & WIC",
      keywords: %w[food hungry groceries meal meals pantry produce calfresh snap ebt wic grain collard bread sourdough garden seed pet kibble],
      categories: %w[food garden co_ops mutual_aid pets social_services],
      tips: [
        "3-Day Expedited CalFresh: Households with <$150 monthly income and <$100 cash (or rent+utilities > monthly income) qualify for emergency EBT within 3 days.",
        "Zero Asset Test & Public Charge Safe: Checking/savings balances do not disqualify CalFresh applicants, and SNAP/Medi-Cal do not affect immigration Public Charge.",
        "Zero-Means-Testing Mutual Aid: Add any free pantry box, worker co-op loaf, garden start, or pet kibble share directly to your Care Basket at $0."
      ],
      forms: ["Social Services: CalFresh / SNAP, Medi-Cal & LIHEAP Packet"]
    },
    {
      key: :housing_and_legal,
      title: "Eviction Defense, Rent Relief & Tenant Legal Aid",
      keywords: %w[eviction landlord rent housing notice ud-105 lease mold repair utility pg&e liheap legal court expungement immigration municipal id transit paratransit],
      categories: %w[legal_aid housing social_services public_sector],
      tips: [
        "Urgent 10-Business-Day Rule: If served an Unlawful Detainer summons, file an Answer (UD-105) within 10 court business days to prevent default lockout.",
        "Emergency Rent & LIHEAP Relief: Combine Alameda County / local back-rent grants with LIHEAP utility shutoff protection.",
        "No-Cost Municipal ID & Paratransit: Fruitvale Civic Hub issues fee-waived City IDs and Clipper START / East Bay Paratransit cards."
      ],
      forms: [
        "Legal Aid: Eviction Defense & Record Expungement Intake",
        "Housing: Emergency Rent Relief & Habitability Packet",
        "Public Sector: Municipal ID & Paratransit Fee Waiver"
      ]
    },
    {
      key: :health_and_safety,
      title: "Full-Scope Medi-Cal, Medical Equipment & Harm Reduction",
      keywords: %w[health medical medi-cal ihss doctor nurse mask n95 filter walker mobility blood pressure mental therapy counseling trauma safety narcan escort],
      categories: %w[health medical mental_health public_safety],
      tips: [
        "Full-Scope Medi-Cal & IHSS: Open to income-eligible California residents of all ages regardless of immigration status, with zero asset limit.",
        "ADA Durable Medical Equipment: West County Sanctuary lends sanitized walkers, blood pressure cuffs, N95 respirators, and Narcan with home courier delivery."
      ],
      forms: ["Social Services: CalFresh / SNAP, Medi-Cal & LIHEAP Packet"]
    },
    {
      key: :veterans_youth_and_workers,
      title: "Veterans VA Benefits, Youth Care & Worker Solidarity",
      keywords: %w[veteran va dd-214 disability employment job union boot osha laptop computer education ged esl youth diaper formula backpack art screenprint soccer park],
      categories: %w[veteran_services employment education youth_services arts recreation],
      tips: [
        "$0 VA Intent to File (Form 21-0966): Locks in up to 12 months of retroactive VA disability back-pay while accredited peer advocates assemble your DD-214 claim.",
        "Youth & Worker Mutual Aid: Request refurbished Linux laptops, OSHA-10 steel-toe boots, infant diapers/formula, and union apprenticeship referrals."
      ],
      forms: ["Veteran Services: VA Disability Claim & DD-214 Support Packet"]
    }
  ].freeze

  attr_reader :node_code

  def initialize(node_code: CommonNeed.local_node_code)
    @node_code = node_code.to_s
  end

  def call(prompt:, extra_live_items: [])
    clean_prompt = prompt.to_s.strip
    catalog = live_catalog_items(extra_live_items: extra_live_items)
    events = live_calendar_events

    tokens = clean_prompt.downcase.scan(/[a-z0-9-]+/).select { |t| t.length >= 2 }
    matched_domains = match_domains(tokens)
    overview = clean_prompt.empty? || tokens.empty? || clean_prompt.downcase.include?("everything") || clean_prompt.downcase.include?("all free")

    domain_cats = matched_domains.flat_map { |d| d[:categories] }.uniq
    matched_items = rank_items(catalog, tokens, domain_cats, overview: overview)
    matched_events = rank_events(events, tokens, domain_cats)
    expert_tips = matched_domains.flat_map { |d| d[:tips] }.uniq.first(4)
    recommended_forms = matched_domains.flat_map { |d| d[:forms] }.uniq
    recommended_forms = [CommonNeed::PAPERWORK_TEMPLATES.first] if recommended_forms.empty?

    {
      node_code: node_code,
      external_bytes_sent: 0,
      system_prompt: KIN_SYSTEM_PROMPT,
      catalog_count: catalog.size,
      matched_domains: matched_domains.map { |d| d[:title] },
      matched_items: matched_items,
      matched_events: matched_events,
      expert_tips: expert_tips,
      recommended_forms: recommended_forms,
      reply_html: render_reply_html(
        matched_items: matched_items,
        matched_events: matched_events,
        matched_domains: matched_domains,
        expert_tips: expert_tips,
        recommended_forms: recommended_forms,
        catalog_count: catalog.size,
        overview: overview
      )
    }
  end

  def live_catalog_items(extra_live_items: [])
    db_items = load_database_service_items
    extra = Array(extra_live_items).filter_map { |raw| normalize_external_item(raw) }
    combined = extra + db_items
    combined.uniq { |item| item[:title].to_s.downcase }
  end

  def live_calendar_events
    return [] unless defined?(CalendarEvent) && CalendarEvent.respond_to?(:ordered)

    CalendarEvent.ordered.map do |ev|
      {
        title: ev.title,
        date_time_badge: ev.date_time_badge,
        host_sub: ev.host_sub,
        description: ev.description,
        keywords: ev.keywords.to_s
      }
    end
  rescue StandardError
    []
  end

  private

  def load_database_service_items
    return [] unless defined?(ServiceItem) && ServiceItem.respond_to?(:in_stock)

    ServiceItem.in_stock.includes(:hub).ordered.map do |rec|
      hub_name = rec.hub&.title_text || "Local Node Verified Partner Hub"
      {
        title: rec.title,
        category: rec.category_key,
        category_chip: rec.category_chip,
        hub_title: hub_name,
        short_hub: rec.hub&.short_name || hub_name.split(" ").first(3).join(" "),
        distance_miles: rec.hub&.formatted_distance_miles || "1.2",
        tags_summary: rec.dietary_and_safety_tags.to_s,
        yield_summary: rec.yield_summary.to_s,
        stock_quantity: rec.stock_quantity.to_i,
        action_type: rec.paperwork_mode? ? :ai_paperwork : :add_share,
        paperwork_template: rec.paperwork_template_name,
        basket_item_name: rec.basket_item_name || rec.title,
        live_surplus: rec.live_surplus?
      }
    end
  rescue StandardError
    []
  end

  def normalize_external_item(raw)
    return nil unless raw.is_a?(Hash)

    title = (raw[:title] || raw["title"] || raw[:name] || raw["name"]).to_s.strip
    return nil if title.empty?

    qty = (raw[:stock_quantity] || raw["stock_quantity"] || raw[:qty] || raw["qty"] || 20).to_i
    hub_title = (raw[:hub_title] || raw["hub_title"] || "East Oakland Collective Pantry & Commons").to_s
    {
      title: title,
      category: (raw[:category] || raw["category"] || "food").to_s,
      category_chip: "🆕 LIVE PARTNER SURPLUS",
      hub_title: hub_title,
      short_hub: hub_title.split(" ").first(3).join(" "),
      distance_miles: "1.2",
      tags_summary: (raw[:tags_summary] || raw["tags_summary"] || "Fresh Partner Surplus • Zero Means-Testing").to_s,
      yield_summary: "Live Surplus: #{qty} left on #{node_code}",
      stock_quantity: qty,
      action_type: :add_share,
      live_surplus: true
    }
  end

  def match_domains(tokens)
    scored = SOCIAL_SERVICE_DOMAINS.map do |domain|
      score = tokens.sum { |tok| domain[:keywords].any? { |kw| kw.include?(tok) || tok.include?(kw) } ? 1 : 0 }
      [domain, score]
    end
    hits = scored.select { |_, s| s.positive? }.sort_by { |_, s| -s }.map(&:first)
    hits.any? ? hits.first(2) : [SOCIAL_SERVICE_DOMAINS.first]
  end

  def rank_items(catalog, tokens, domain_cats, overview: false)
    return catalog.first(6) if overview

    scored = catalog.map do |item|
      haystack = "#{item[:title]} #{item[:category]} #{item[:tags_summary]} #{item[:hub_title]}".downcase
      score = item[:live_surplus] ? 3 : 0
      tokens.each do |tok|
        score += 6 if item[:title].to_s.downcase.include?(tok)
        score += 2 if haystack.include?(tok)
      end
      score += 3 if domain_cats.include?(item[:category].to_s)
      [item, score]
    end

    matches = scored.select { |_, s| s.positive? }.sort_by { |_, s| -s }.map(&:first)
    matches.any? ? matches.first(5) : catalog.first(4)
  end

  def rank_events(events, tokens, domain_cats)
    scored = events.map do |ev|
      haystack = "#{ev[:title]} #{ev[:description]} #{ev[:keywords]}".downcase
      score = 0
      tokens.each { |tok| score += 3 if haystack.include?(tok) }
      domain_cats.each { |cat| score += 1 if haystack.include?(cat.tr("_", " ")) }
      [ev, score]
    end
    scored.select { |_, s| s >= 2 }.sort_by { |_, s| -s }.map(&:first).first(2)
  end

  def render_reply_html(matched_items:, matched_events:, matched_domains:, expert_tips:, recommended_forms:, catalog_count:, overview: false)
    domain_heading = if overview
                       "Live Free Goods, Surplus & Services Index (#{catalog_count} Active on #{node_code})"
                     else
                       matched_domains.map { |d| d[:title] }.join(" + ")
                     end

    items_html = matched_items.map do |item|
      surplus_badge = item[:live_surplus] ? '<span style="color:#120924; background:var(--lime-bright); padding:1px 5px; border-radius:4px; font-size:9.5px; font-weight:800; margin-right:4px;">LIVE SURPLUS</span>' : ""
      "• #{surplus_badge}<strong>#{escape_html(item[:title])}</strong> — #{escape_html(item[:hub_title])} (#{escape_html(item[:yield_summary])})"
    end.join("<br>")

    tips_html = expert_tips.map { |tip| "• #{escape_html(tip)}" }.join("<br>")

    events_html = if matched_events.any?
                    ev_lines = matched_events.map { |ev| "• <strong>#{escape_html(ev[:title])}</strong> (#{escape_html(ev[:date_time_badge])})" }.join("<br>")
                    "<div style=\"margin-top:8px;\"><strong>📅 Matching Local Clinics & Pop-Ups:</strong><br>#{ev_lines}</div>"
                  else
                    ""
                  end

    <<~HTML.strip
      <div><strong>#{escape_html(domain_heading)}</strong></div>
      <div style="margin-top:6px;"><strong>📦 Live Free Goods & Services Matched on #{escape_html(node_code)}:</strong><br>#{items_html}</div>
      <div style="margin-top:8px;"><strong>🧭 Resource Navigation & Eligibility Guidance:</strong><br>#{tips_html}</div>
      #{events_html}
      <div style="margin-top:6px; font-size:11px; opacity:0.88;">Recommended Encrypted Form: <strong>#{escape_html(recommended_forms.first)}</strong></div>
    HTML
  end

  def escape_html(str)
    str.to_s.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;").gsub('"', "&quot;")
  end
end
