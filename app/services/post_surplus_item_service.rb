# frozen_string_literal: true

class PostSurplusItemService
  Result = Struct.new(:success?, :service_item, :error, keyword_init: true)

  CATEGORY_CHIPS = {
    "food" => "🍎 FOOD",
    "mutual_aid" => "🤝 MUTUAL AID",
    "co_ops" => "🌻 CO-OPS",
    "garden" => "🌱 GARDEN",
    "pets" => "🐾 PETS",
    "health" => "😷 HEALTH",
    "medical" => "🩺 MEDICAL",
    "mental_health" => "🧠 MENTAL HEALTH",
    "public_safety" => "🛟 PUBLIC SAFETY",
    "legal_aid" => "⚖️ LEGAL AID",
    "housing" => "🏠 HOUSING",
    "social_services" => "📋 SOCIAL SERVICES",
    "public_sector" => "🏛️ PUBLIC SECTOR",
    "veteran_services" => "🎖️ VETERAN SERVICES",
    "employment" => "🛠️ EMPLOYMENT",
    "education" => "📚 EDUCATION",
    "youth_services" => "🎒 YOUTH SERVICES",
    "arts" => "🎨 ARTS",
    "recreation" => "⚽ RECREATION"
  }.freeze

  def initialize(hub:, user:, params: {})
    @hub = hub
    @user = user
    @params = params.respond_to?(:to_h) ? params.to_h : {}
  end

  def call
    category = @params[:category_key].presence || @params[:category].presence || "food"
    title = (@params[:title].presence || @params[:name]).to_s.strip
    return Result.new(success?: false, error: "Title is required") if title.empty?

    qty = (@params[:stock_quantity] || @params[:quantity] || 20).to_i
    return Result.new(success?: false, error: "Stock quantity must be greater than 0") if qty <= 0

    item = ServiceItem.create!(
      hub: @hub,
      created_by: @user,
      category_key: category,
      category_chip: CATEGORY_CHIPS.fetch(category, "🆕 LIVE SURPLUS"),
      title: title,
      dietary_and_safety_tags: @params[:dietary_and_safety_tags].presence || "Fresh Surplus • Local Node #{CommonNeed.local_node_code}",
      yield_summary: "Live Surplus: #{qty} left • Zero Means-Testing",
      stock_quantity: qty,
      weight_lbs: (@params[:weight_lbs] || 10.0).to_f,
      interaction_mode: "add_share",
      cta_label: "+ Add Share",
      basket_item_name: title,
      basket_hub_label: @hub.short_name,
      live_surplus: true,
      pickup_coordinates: @hub.coordinates,
      state: "available"
    )

    Result.new(success?: true, service_item: item)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end
end
