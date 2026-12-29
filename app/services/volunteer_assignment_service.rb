# frozen_string_literal: true

class VolunteerAssignmentService
  LOOP_DEFAULTS = {
    "east_oakland" => {
      shift_code: "SHIFT #OAK-409",
      volunteer_name: "Marcus Vance",
      route_title: "Deep East Oakland → West County Loop",
      covered_hub_slugs: %w[east-oakland west-county interfaith-sanctuary]
    },
    "fruitvale" => {
      shift_code: "SHIFT #OAK-412",
      volunteer_name: "Elena R.",
      route_title: "Fruitvale & San Antonio Community Loop",
      covered_hub_slugs: %w[fruitvale san-antonio fruitvale-senior-lunch east-bay-pop-ed oakland-labor-advocacy]
    }
  }.freeze

  Assignment = Struct.new(:volunteer, :volunteer_name, :shift_code, :loop_key, :route_title, :timebank_entry, keyword_init: true)

  def initialize(hub_slugs: [])
    @hub_slugs = Array(hub_slugs).map(&:to_s).reject(&:empty?).uniq
  end

  def call
    matched_shift = find_best_shift
    if matched_shift
      loop_key = matched_shift.loop_key.presence || infer_loop_key
      defaults = LOOP_DEFAULTS.fetch(loop_key, LOOP_DEFAULTS["east_oakland"])
      return Assignment.new(
        volunteer: matched_shift.user,
        volunteer_name: matched_shift.user&.name.presence || defaults[:volunteer_name],
        shift_code: normalize_shift_code(matched_shift.shift_code, defaults[:shift_code]),
        loop_key: loop_key,
        route_title: matched_shift.shift_title.presence || defaults[:route_title],
        timebank_entry: matched_shift
      )
    end

    loop_key = infer_loop_key
    defaults = LOOP_DEFAULTS.fetch(loop_key, LOOP_DEFAULTS["east_oakland"])
    Assignment.new(
      volunteer: loop_key == "east_oakland" ? fallback_volunteer_user : nil,
      volunteer_name: defaults[:volunteer_name],
      shift_code: defaults[:shift_code],
      loop_key: loop_key,
      route_title: defaults[:route_title],
      timebank_entry: nil
    )
  end

  private

  def find_best_shift
    return nil unless defined?(TimebankEntry) && TimebankEntry.respond_to?(:all)

    shifts = TimebankEntry.includes(:user).order(:id).to_a
    return nil if shifts.empty?

    scored = shifts.map do |shift|
      covered = Array(shift.covered_hub_slugs)
      overlap = (@hub_slugs & covered).size
      claimed_bonus = shift.claimed? ? 0.5 : 0.0
      [overlap + claimed_bonus, overlap, shift]
    end

    _, best_overlap, best_shift = scored.max_by { |score, overlap, _| [overlap, score] }
    return best_shift if best_overlap.positive?

    target_loop = infer_loop_key
    shifts.find { |s| s.loop_key == target_loop } || shifts.first
  end

  def infer_loop_key
    return "east_oakland" if @hub_slugs.empty?

    fruitvale_hits = (@hub_slugs & LOOP_DEFAULTS["fruitvale"][:covered_hub_slugs]).size
    east_hits = (@hub_slugs & LOOP_DEFAULTS["east_oakland"][:covered_hub_slugs]).size

    fruitvale_hits > east_hits ? "fruitvale" : "east_oakland"
  end

  def normalize_shift_code(raw, fallback_code = "SHIFT #OAK-409")
    code = raw.to_s.strip.upcase
    return fallback_code if code.empty?
    return code if code.start_with?("SHIFT #")
    return "SHIFT ##{code.delete_prefix('SHIFT-').delete_prefix('#')}" if code.include?("OAK-")

    fallback_code
  end

  def fallback_volunteer_user
    return nil unless defined?(User) && User.respond_to?(:find_by)

    User.find_by(email_address: "marcus@oakland-node.org") ||
      User.where("? = ANY(roles)", "volunteer").first
  end
end
