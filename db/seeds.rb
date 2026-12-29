# frozen_string_literal: true

# Idempotent seed data for The Common Need Standalone Rails 8 PWA (#OAK-01).
# Mirrors the exact initial UI state so first-load rendering matches the visual baseline 1:1.

module CommonNeedSeeder
  module_function

  def run!
    users = seed_users!
    partners = seed_partner_organizations!(users)
    hubs = seed_hubs_and_service_items!(partners, users)
    seed_pending_partner_hub!(partners)
    seed_basket_and_deliveries!(users, hubs)
    seed_timebank_shifts!(users)
    seed_calendar_events!(hubs, users)
    seed_organization_ratings!(hubs)
    seed_governance_proposals!
    seed_moderation_flags!
    seed_federated_nodes_and_requests!
  end

  def seed_users!
    accounts = [
      {
        email_address: "rosa@oakland-node.org",
        name: "Rosa Morales",
        address: "1420 62nd Ave, Oakland, CA 94621",
        node_code: "#OAK-01",
        primary_role: "member",
        roles: %w[member]
      },
      {
        email_address: "marcus@oakland-node.org",
        name: "Marcus Vance",
        address: "3115 San Pablo Ave, Oakland, CA 94608",
        node_code: "#OAK-01",
        primary_role: "volunteer",
        roles: %w[member volunteer]
      },
      {
        email_address: "elena@eastoaklandpantry.org",
        name: "Elena Rostova",
        address: "7800 MacArthur Blvd, Oakland, CA 94605",
        node_code: "#OAK-01",
        primary_role: "nonprofit",
        roles: %w[member partner]
      },
      {
        email_address: "admin@oakland-node.org",
        name: "Maya Lin (Local Node Admin)",
        address: "7800 MacArthur Blvd, Oakland, CA 94605",
        node_code: "#OAK-01",
        primary_role: "localnode",
        roles: %w[member volunteer partner local_node_admin]
      },
      {
        email_address: "federation@commonneed.org",
        name: "Devon Reyes (Federation Coordinator)",
        address: "7800 MacArthur Blvd, Oakland, CA 94605",
        node_code: "#OAK-01",
        primary_role: "network",
        roles: %w[member volunteer partner local_node_admin federation_admin]
      }
    ]

    accounts.each_with_object({}) do |attrs, memo|
      user = User.find_or_initialize_by(email_address: attrs[:email_address])
      user.assign_attributes(attrs)
      user.password = "solidarity-oak-01" if user.password_digest.blank?
      user.save!
      memo[attrs[:email_address]] = user
    end
  end

  def seed_partner_organizations!(users)
    admin = users["admin@oakland-node.org"]
    elena = users["elena@eastoaklandpantry.org"]

    orgs = [
      {
        slug: "east-oakland",
        name: "East Oakland Collective Pantry & Commons",
        ein_number: "94-3108422",
        hub_address: "7800 MacArthur Blvd, Oakland, CA",
        collective_charter_accepted: true,
        verification_status: :verified,
        owner: elena,
        verified_by: admin,
        verified_at: Time.current
      },
      {
        slug: "west-county",
        name: "West County Health, Medical & Crisis Sanctuary",
        ein_number: "94-4102938",
        hub_address: "3115 San Pablo Ave, Oakland, CA",
        collective_charter_accepted: true,
        verification_status: :verified,
        owner: elena,
        verified_by: admin,
        verified_at: Time.current
      },
      {
        slug: "fruitvale",
        name: "Fruitvale Legal, Housing, Veterans & Civic Resource Hub",
        ein_number: "94-5291044",
        hub_address: "3301 E 12th St, Oakland, CA",
        collective_charter_accepted: true,
        verification_status: :verified,
        owner: elena,
        verified_by: admin,
        verified_at: Time.current
      },
      {
        slug: "san-antonio",
        name: "San Antonio Arts, Youth, Education & Worker Center",
        ein_number: "94-6182035",
        hub_address: "2200 Foothill Blvd, Oakland, CA",
        collective_charter_accepted: true,
        verification_status: :verified,
        owner: elena,
        verified_by: admin,
        verified_at: Time.current
      },
      {
        slug: "east-bay-pop-ed",
        name: "East Bay Popular Education & Political Study Collective",
        ein_number: "94-8041120",
        hub_address: "4120 International Blvd, Oakland, CA",
        collective_charter_accepted: true,
        verification_status: :verified,
        owner: elena,
        verified_by: admin,
        verified_at: Time.current
      },
      {
        slug: "oakland-labor-advocacy",
        name: "Oakland Tenants Union & Rank-and-File Labor Solidarity Center",
        ein_number: "94-8152231",
        hub_address: "1918 Lakeshore Ave, Oakland, CA",
        collective_charter_accepted: true,
        verification_status: :verified,
        owner: elena,
        verified_by: admin,
        verified_at: Time.current
      },
      {
        slug: "interfaith-sanctuary",
        name: "East Oakland Interfaith Sanctuary & Sacred Commons Network",
        ein_number: "94-8263342",
        hub_address: "6420 Foothill Blvd, Oakland, CA",
        collective_charter_accepted: true,
        verification_status: :verified,
        owner: elena,
        verified_by: admin,
        verified_at: Time.current
      },
      {
        slug: "fruitvale-senior-lunch",
        name: "Fruitvale Senior Lunch Project",
        ein_number: "94-7728190",
        hub_address: "3410 E 14th St, Oakland, CA",
        collective_charter_accepted: true,
        verification_status: :pending,
        owner: nil,
        verified_by: nil,
        verified_at: nil
      }
    ]

    orgs.each_with_object({}) do |attrs, memo|
      slug = attrs.delete(:slug)
      org = PartnerOrganization.find_or_initialize_by(ein_number: attrs[:ein_number])
      org.assign_attributes(attrs.merge(node_code: "#OAK-01"))
      org.save!
      memo[slug] = org
    end
  end

  def seed_hubs_and_service_items!(partners, users)
    elena = users["elena@eastoaklandpantry.org"]

    hubs_data = [
      {
        slug: "east-oakland",
        display_order: 1,
        badge_label: "NO MEANS-TESTING",
        member_audit_score: 4.9,
        title: "East Oakland Collective Pantry & Commons",
        short_name: "East Oakland Hub",
        categories_summary: "Food, Mutual Aid, Co-ops, Urban Garden & Pet Care",
        distance_miles: 1.2,
        address: "7800 MacArthur Blvd, Oakland, CA",
        lat: 37.7651,
        lng: -122.1755,
        ein_number: "94-3108422",
        surplus_nourishment_lbs_monthly: 520,
        staff_hours_reclaimed_weekly: 18.5,
        node_code: "#OAK-01",
        description: "Neighbor-led food sovereignty hub uniting produce recovery, mutual aid resilience kits, worker co-op baking, urban gardening, and companion animal care with zero means-testing.",
        governance_model: "Open Member Assembly (1 Member = 1 Vote)",
        hours_summary: "Tue–Sat 9:00 AM – 6:00 PM",
        contact_channel: "desk@eastoaklandpantry.org • #OAK-01 Inbox",
        languages_spoken: ["English", "Español", "Mam"],
        accessibility_features: ["ADA Ramp", "Childcare Space", "Porch Delivery Available", "Fragrance-Free Pantry Hour"],
        community_services: [
          "Weekly Harvest Produce & Staple Grain Distribution",
          "Emergency Power-Outage & Hygiene Mutual Aid Kits",
          "Urban Garden Soil Testing & Seed Library",
          "Monthly Mobile Street Vet & Pet Supply Pop-Up"
        ],
        category_keys: %w[food mutual_aid co_ops garden pets social_justice],
        items: [
          {
            display_order: 1,
            category_key: "food",
            category_chip: "🍎 FOOD",
            title: "Organic Collard Greens, Kale & 25lb Staple Grain Box",
            dietary_and_safety_tags: "Vegan / GF / Halal • Fresh Greens + Rice, Pinto Beans & Oats",
            yield_summary: "Yield: ~39 Nourishing Family Meals (28 lbs) • High Stock",
            stock_quantity: 24,
            meals_count: 39,
            weight_lbs: 28.0,
            protective_gear_count: 0,
            interaction_mode: "stepper",
            stepper_key: "collards",
            initial_qty: 1,
            cta_label: "1"
          },
          {
            display_order: 2,
            category_key: "mutual_aid",
            category_chip: "🤝 MUTUAL AID",
            title: "Neighborhood Solidarity Hygiene, First-Aid & Power Outage Kit",
            dietary_and_safety_tags: "Community-Packed Mutual Aid Tote • Solar Lantern & Battery Bank",
            yield_summary: "Yield: Household Resilience & Neighbor Check-In Kit • Available",
            stock_quantity: 18,
            weight_lbs: 6.0,
            interaction_mode: "add_share",
            cta_label: "+ Add Share",
            basket_item_name: "Mutual Aid Solidarity & Lantern Kit",
            basket_hub_label: "Mutual Aid • East Oakland Hub"
          },
          {
            display_order: 3,
            category_key: "co_ops",
            category_chip: "🌻 CO-OPS",
            title: "Worker Co-op Sourdough Loaves, Olive Oil & Bulk Roast Share",
            dietary_and_safety_tags: "East Bay Cooperative Network • Baked & Packed by Worker-Owners",
            yield_summary: "Yield: 2 Whole Wheat Loaves + 16oz Olive Oil • Cooperative Surplus",
            stock_quantity: 15,
            meals_count: 10,
            weight_lbs: 5.5,
            interaction_mode: "add_share",
            cta_label: "+ Add Share",
            basket_item_name: "Worker Co-op Sourdough & Olive Oil Share",
            basket_hub_label: "Co-ops • East Oakland Hub"
          },
          {
            display_order: 4,
            category_key: "garden",
            category_chip: "🌱 GARDEN",
            title: "Urban Garden Seed Kit, 12 Vegetable Starts & Organic Compost",
            dietary_and_safety_tags: "Heirloom Tomatoes, Collards, Cilantro & 20lb Soil Amendments",
            yield_summary: "Yield: Home/Community Plot Food Sovereignty Kit • Available",
            stock_quantity: 20,
            weight_lbs: 20.0,
            interaction_mode: "add_share",
            cta_label: "+ Add Share",
            basket_item_name: "Urban Garden Starts & Compost Kit",
            basket_hub_label: "Garden • East Oakland Hub"
          },
          {
            display_order: 5,
            category_key: "pets",
            category_chip: "🐾 PETS",
            title: "Companion Animal Kibble (20lb Dog/Cat), Flea Care & Leash Kit",
            dietary_and_safety_tags: "Grain-Free Kibble + Wet Food + Topical Flea Prevention",
            yield_summary: "Yield: 3-Week Companion Pet Nutrition & Care Supply",
            stock_quantity: 16,
            weight_lbs: 20.0,
            interaction_mode: "add_share",
            cta_label: "+ Add Share",
            basket_item_name: "20lb Pet Kibble & Flea Care Pack",
            basket_hub_label: "Pets • East Oakland Hub"
          }
        ]
      },
      {
        slug: "west-county",
        display_order: 2,
        badge_label: "IMMUNOCOMPROMISED PRIORITY",
        member_audit_score: 5.0,
        title: "West County Health, Medical & Crisis Sanctuary",
        short_name: "West County Hub",
        categories_summary: "Health, Medical Equipment, Mental Health & Public Safety",
        distance_miles: 2.4,
        address: "3115 San Pablo Ave, Oakland, CA",
        lat: 37.8215,
        lng: -122.2769,
        ein_number: "94-4102938",
        surplus_nourishment_lbs_monthly: 620,
        staff_hours_reclaimed_weekly: 14.0,
        node_code: "#OAK-01",
        description: "Community-run health sanctuary offering respiratory protection, durable medical equipment loans, bilingual peer trauma counseling, and non-carceral harm reduction care.",
        governance_model: "Care Worker & Peer Patient Cooperative",
        hours_summary: "Mon–Sat 10:00 AM – 6:00 PM",
        contact_channel: "care@westcountysanctuary.org • #OAK-01 Inbox",
        languages_spoken: ["English", "Español", "Cantonese"],
        accessibility_features: ["Outdoor / HEPA Filtered", "Fragrance-Free Zone", "ADA Ground Entry", "Quiet Sensory Room"],
        community_services: [
          "Street Medicine & Blood Pressure Screenings",
          "Durable Medical Equipment Fitting & Loan Library",
          "Bilingual Peer Mental Health & Somatic Circles",
          "Harm-Reduction Narcan Distribution & Safety Escorts"
        ],
        category_keys: %w[health medical mental_health public_safety advocacy],
        items: [
          {
            display_order: 1,
            category_key: "health",
            category_chip: "😷 HEALTH",
            title: "N95 Particulate Respirator Masks (20-Pack) & MERV-13 Air Filter",
            dietary_and_safety_tags: "NIOSH Approved Respirators + Clean Air Box Fan Filter",
            yield_summary: "Yield: Household Respiratory & Smoke Defense • High Stock",
            stock_quantity: 40,
            weight_lbs: 1.0,
            protective_gear_count: 20,
            interaction_mode: "stepper",
            stepper_key: "masks",
            initial_qty: 1,
            cta_label: "1"
          },
          {
            display_order: 2,
            category_key: "medical",
            category_chip: "🩺 MEDICAL",
            title: "Folding Mobility Walker, Blood Pressure Cuff & Wound Care Kit",
            dietary_and_safety_tags: "ADA Durable Medical Equipment + Home Clinical Diagnostics",
            yield_summary: "Yield: Home Medical Recovery & Mobility Support • Sanitized",
            stock_quantity: 12,
            weight_lbs: 8.5,
            protective_gear_count: 3,
            interaction_mode: "add_share",
            cta_label: "+ Request Item",
            basket_item_name: "Medical Mobility Walker & BP Monitor",
            basket_hub_label: "Medical • West County Hub"
          },
          {
            display_order: 3,
            category_key: "mental_health",
            category_chip: "🧠 MENTAL HEALTH",
            title: "Bilingual Peer Trauma Counseling & Somatic Grounding Care Kit",
            dietary_and_safety_tags: "Confidential 1-on-1 Therapist/Peer Session + Weighted Blanket",
            yield_summary: "Yield: Non-Carceral Emotional Support & Stress Relief Delivery",
            stock_quantity: 15,
            weight_lbs: 12.0,
            protective_gear_count: 1,
            interaction_mode: "add_share",
            cta_label: "+ Book & Deliver",
            basket_item_name: "Mental Health Counseling & Grounding Kit",
            basket_hub_label: "Mental health • West County Hub"
          },
          {
            display_order: 4,
            category_key: "public_safety",
            category_chip: "🛟 PUBLIC SAFETY",
            title: "Narcan Overdose Reversal (2-Pack), Fire Blanket & Night Escort",
            dietary_and_safety_tags: "Community Harm Reduction + Senior/Shift-Worker Accompaniment",
            yield_summary: "Yield: Neighborhood Life-Safety & Non-Police De-Escalation",
            stock_quantity: 30,
            weight_lbs: 2.5,
            protective_gear_count: 2,
            interaction_mode: "add_share",
            cta_label: "+ Add Safety Kit",
            basket_item_name: "Public Safety Narcan & Fire Blanket Kit",
            basket_hub_label: "Public safety • West County Hub"
          }
        ]
      },
      {
        slug: "fruitvale",
        display_order: 3,
        badge_label: "ADVOCACY & PAPERWORK",
        member_audit_score: 4.95,
        title: "Fruitvale Legal, Housing, Veterans & Civic Resource Hub",
        short_name: "Fruitvale Hub",
        categories_summary: "Legal Aid, Housing, Social Services, Public Sector & Veterans",
        distance_miles: 1.5,
        address: "3301 E 12th St, Oakland, CA",
        lat: 37.7756,
        lng: -122.2241,
        ein_number: "94-5291044",
        surplus_nourishment_lbs_monthly: 480,
        staff_hours_reclaimed_weekly: 22.0,
        node_code: "#OAK-01",
        description: "Multi-lingual legal defense, tenant housing advocacy, public benefits navigation, and accredited veteran advocacy hub built to protect neighbors from displacement and red tape.",
        governance_model: "Tenant & Legal Worker Collective Board",
        hours_summary: "Mon–Fri 9:30 AM – 5:30 PM",
        contact_channel: "intake@fruitvalecivichub.org • #OAK-01 Inbox",
        languages_spoken: ["English", "Español", "Mam", "Vietnamese"],
        accessibility_features: ["Multilingual Interpretation", "ADA Elevator", "Hybrid Video Clinics", "Confidential Intake Booths"],
        community_services: [
          "Eviction Defense & Record Expungement Legal Clinics",
          "Emergency Rent Relief & Habitability Advocacy",
          "CalFresh, Medi-Cal, WIC & LIHEAP Navigation",
          "Municipal ID, Clipper START & VA Claims Desk"
        ],
        category_keys: %w[legal_aid housing social_services public_sector veteran_services advocacy social_justice],
        items: [
          {
            display_order: 1,
            category_key: "legal_aid",
            category_chip: "⚖️ LEGAL AID",
            title: "Eviction Defense, Record Expungement & Immigration Legal Clinic",
            dietary_and_safety_tags: "Unlawful Detainer Answer + Wage Theft & Asylum Legal Aid",
            yield_summary: "Yield: Licensed Legal Representation + Courier Court Filing",
            stock_quantity: 25,
            weight_lbs: 0.5,
            interaction_mode: "ai_paperwork",
            cta_label: "🧭 Start Legal",
            paperwork_template_name: "Legal Aid Eviction Defense & Expungement Intake"
          },
          {
            display_order: 2,
            category_key: "housing",
            category_chip: "🏠 HOUSING",
            title: "Emergency Rent Relief Application & Home Weatherization/Mold Kit",
            dietary_and_safety_tags: "Tenant Habitability Repair Kit + Back-Rent Stabilization Grant",
            yield_summary: "Yield: Eviction Prevention + Delivered Dehumidifier/Draft Seals",
            stock_quantity: 20,
            weight_lbs: 9.0,
            interaction_mode: "ai_paperwork",
            cta_label: "🧭 Housing Help",
            paperwork_template_name: "Housing Rent Relief & Habitability Packet"
          },
          {
            display_order: 3,
            category_key: "social_services",
            category_chip: "📋 SOCIAL SERVICES",
            title: "CalFresh / SNAP, Medi-Cal, WIC & LIHEAP Utility Arrears Filing",
            dietary_and_safety_tags: "Resource Navigator Auto-Fill + Bilingual Caseworker Verification",
            yield_summary: "Yield: 3-Day Expedited Benefits + Courier Printed Form Delivery",
            stock_quantity: 50,
            weight_lbs: 0.5,
            interaction_mode: "ai_paperwork",
            cta_label: "🧭 Auto-Fill",
            paperwork_template_name: "Social Services CalFresh, Medi-Cal & LIHEAP Packet"
          },
          {
            display_order: 4,
            category_key: "public_sector",
            category_chip: "🏛️ PUBLIC SECTOR",
            title: "Municipal City ID, Clipper START Transit & Paratransit Enrollment",
            dietary_and_safety_tags: "City/County Fee-Waiver Vouchers + East Bay Paratransit Setup",
            yield_summary: "Yield: Official Municipal ID + No-Cost Regional Transit Access",
            stock_quantity: 35,
            weight_lbs: 0.5,
            interaction_mode: "ai_paperwork",
            cta_label: "🧭 Enroll Now",
            paperwork_template_name: "Public Sector Municipal ID & Paratransit Waiver"
          },
          {
            display_order: 5,
            category_key: "veteran_services",
            category_chip: "🎖️ VETERAN SERVICES",
            title: "Veterans VA Disability Claim Filing, DD-214 & Supportive Care Pack",
            dietary_and_safety_tags: "Accredited Veteran Peer Advocate + Cold-Weather & Pantry Bundle",
            yield_summary: "Yield: VA Benefits Navigation + Home-Delivered Veteran Care Tote",
            stock_quantity: 20,
            meals_count: 12,
            weight_lbs: 10.0,
            protective_gear_count: 2,
            interaction_mode: "ai_paperwork",
            cta_label: "🧭 VA Support",
            paperwork_template_name: "Veteran Services VA Claim & DD-214 Support Packet"
          }
        ]
      },
      {
        slug: "san-antonio",
        display_order: 4,
        badge_label: "CULTURE, YOUTH & JOBS",
        member_audit_score: 4.92,
        title: "San Antonio Arts, Youth, Education & Worker Center",
        short_name: "San Antonio Center",
        categories_summary: "Employment, Education, Youth Services, Arts & Recreation",
        distance_miles: 1.8,
        address: "2200 Foothill Blvd, Oakland, CA",
        lat: 37.7854,
        lng: -122.2385,
        ein_number: "94-6182035",
        surplus_nourishment_lbs_monthly: 220,
        staff_hours_reclaimed_weekly: 16.0,
        node_code: "#OAK-01",
        description: "Worker solidarity, union apprenticeship, youth mentorship, digital equity, and community arts center connecting neighbors to dignified jobs and creative power.",
        governance_model: "Youth, Artist & Trade Worker Council",
        hours_summary: "Tue–Sun 11:00 AM – 7:00 PM",
        contact_channel: "hello@sanantonioworkercenter.org • #OAK-01 Inbox",
        languages_spoken: ["English", "Español", "Cantonese", "Arabic"],
        accessibility_features: ["Childcare & Playroom", "ADA Studio Access", "Open Wi-Fi & Laptop Lab", "Transit Voucher Desk"],
        community_services: [
          "Union Apprenticeship Prep & OSHA-10 Gear Library",
          "Refurbished Linux Laptop & Adult ESL/GED Tutoring",
          "Youth STEM Backpacks, Diapers & After-School Care",
          "Community Screenprinting & Open Mural Studio"
        ],
        category_keys: %w[employment education youth_services arts recreation labor political_education],
        items: [
          {
            display_order: 1,
            category_key: "employment",
            category_chip: "🛠️ EMPLOYMENT",
            title: "Union Apprenticeship Prep, OSHA-10 Work Boots/PPE & Resume Clinic",
            dietary_and_safety_tags: "Steel-Toe Boots, High-Vis Vest, Hardhat + Hiring Hall Referral",
            yield_summary: "Yield: Job-Site Safety Gear Delivered + Union Career Placement",
            stock_quantity: 18,
            weight_lbs: 7.5,
            interaction_mode: "add_share",
            cta_label: "+ Add Work Kit",
            basket_item_name: "Employment Work Boots/PPE & Apprenticeship Pack",
            basket_hub_label: "Employment • Worker Center"
          },
          {
            display_order: 2,
            category_key: "education",
            category_chip: "📚 EDUCATION",
            title: "Refurbished Linux Laptop, ESL/GED Study Books & Tutoring Pass",
            dietary_and_safety_tags: "LibreOffice + Offline Kiwix Wikipedia + Bilingual Adult/Youth Prep",
            yield_summary: "Yield: Permanent Household Computer + Weekly Study Support",
            stock_quantity: 10,
            weight_lbs: 6.0,
            interaction_mode: "add_share",
            cta_label: "+ Request Kit",
            basket_item_name: "Education Refurbished Laptop & GED/ESL Kit",
            basket_hub_label: "Education • San Antonio Center"
          },
          {
            display_order: 3,
            category_key: "youth_services",
            category_chip: "🎒 YOUTH SERVICES",
            title: "Youth STEM Backpack, Infant Diapers/Formula & After-School Pass",
            dietary_and_safety_tags: "Size 1–5 Diapers + Formula + K-12 School Supplies & Mentorship",
            yield_summary: "Yield: Complete Early Childhood & Youth Development Bundle",
            stock_quantity: 22,
            weight_lbs: 11.0,
            interaction_mode: "add_share",
            cta_label: "+ Add Youth Pack",
            basket_item_name: "Youth STEM Backpack & Infant Diaper Bundle",
            basket_hub_label: "Youth services • San Antonio Center"
          },
          {
            display_order: 4,
            category_key: "arts",
            category_chip: "🎨 ARTS",
            title: "Community Screenprinting, Acrylic Paint & Muralist Supply Box",
            dietary_and_safety_tags: "24-Color Acrylics, Heavyweight Sketchbooks, Brushes & Linocut Kit",
            yield_summary: "Yield: Home Studio Art Kit + Open Printmaking Workshop Access",
            stock_quantity: 14,
            weight_lbs: 8.0,
            interaction_mode: "add_share",
            cta_label: "+ Add Art Box",
            basket_item_name: "Arts Screenprinting & Painting Studio Box",
            basket_hub_label: "Arts • San Antonio Center"
          },
          {
            display_order: 5,
            category_key: "recreation",
            category_chip: "⚽ RECREATION",
            title: "Neighborhood Soccer/Basketball Gear, Yoga Mat & Regional Park Pass",
            dietary_and_safety_tags: "Size 5 Soccer Ball, Pump, Non-Slip Yoga Mat & Swim/Park Vouchers",
            yield_summary: "Yield: Family Outdoor Recreation & Movement Equipment",
            stock_quantity: 20,
            weight_lbs: 5.0,
            interaction_mode: "add_share",
            cta_label: "+ Add Rec Kit",
            basket_item_name: "Recreation Soccer, Yoga & Park Pass Kit",
            basket_hub_label: "Recreation • San Antonio Center"
          }
        ]
      },
      {
        slug: "east-bay-pop-ed",
        display_order: 5,
        badge_label: "POPULAR EDUCATION",
        member_audit_score: 4.9,
        title: "East Bay Popular Education & Political Study Collective",
        short_name: "East Bay Pop Ed",
        categories_summary: "Political Education, Social Justice, Education & Advocacy",
        distance_miles: 1.3,
        address: "4120 International Blvd, Oakland, CA",
        lat: 37.7721,
        lng: -122.2152,
        ein_number: "94-8041120",
        surplus_nourishment_lbs_monthly: 0,
        staff_hours_reclaimed_weekly: 11.5,
        node_code: "#OAK-01",
        description: "Grassroots reading room, zine press, and bilingual political education school building neighborhood literacy in political economy, mutual aid governance, and collective history.",
        governance_model: "Study-Circle Facilitator Collective",
        hours_summary: "Wed–Sun 12:00 PM – 8:00 PM",
        contact_channel: "study@eastbaypoped.org • #OAK-01 Inbox",
        languages_spoken: ["English", "Español", "Mam"],
        accessibility_features: ["Childcare Space", "Print & Audio Readers", "ADA Entrance", "Hybrid Zoom Link"],
        community_services: [
          "Weekly Political Economy & Mutual Aid Reading Circles",
          "Free Radical Lending Library & Organizing Zine Press",
          "Bilingual Facilitator & Workshop Co-Design Training",
          "Neighborhood History & Tenant Rights Teach-Ins"
        ],
        category_keys: %w[political_education social_justice education advocacy mutual_aid],
        items: [
          {
            display_order: 1,
            category_key: "education",
            category_chip: "📚 EDUCATION",
            title: "Political Economy Reader, Community Organizing Zine Pack & Study Guide",
            dietary_and_safety_tags: "Bilingual EN/ES Print Packet + Discussion Guide + Audio USB",
            yield_summary: "Yield: 4-Week Neighborhood Study Circle Starter Kit • Available",
            stock_quantity: 35,
            weight_lbs: 1.5,
            interaction_mode: "add_share",
            cta_label: "+ Add Reader",
            basket_item_name: "Political Economy Reader & Organizing Zine Pack",
            basket_hub_label: "Education • East Bay Pop Ed"
          }
        ]
      },
      {
        slug: "oakland-labor-advocacy",
        display_order: 6,
        badge_label: "WORKER & TENANT LED",
        member_audit_score: 4.85,
        title: "Oakland Tenants Union & Rank-and-File Labor Solidarity Center",
        short_name: "Labor & Tenants Center",
        categories_summary: "Labor, Advocacy, Social Justice, Housing & Employment",
        distance_miles: 2.1,
        address: "1918 Lakeshore Ave, Oakland, CA",
        lat: 37.8016,
        lng: -122.2533,
        ein_number: "94-8152231",
        surplus_nourishment_lbs_monthly: 0,
        staff_hours_reclaimed_weekly: 15.0,
        node_code: "#OAK-01",
        description: "Worker- and tenant-led advocacy center supporting workplace organizing, wage-theft recovery, strike solidarity funds, and building-level tenant council formation.",
        governance_model: "Delegate Council (Workplaces & Tenant Locals)",
        hours_summary: "Mon–Fri 10:00 AM – 7:00 PM • Sat Clinics",
        contact_channel: "solidarity@oaklandlaborcenter.org • #OAK-01 Inbox",
        languages_spoken: ["English", "Español", "Vietnamese", "Tagalog"],
        accessibility_features: ["Interpreter Hotline", "ADA Meeting Hall", "Evening Childcare", "Confidential Union Intake"],
        community_services: [
          "Rank-and-File Workplace Organizing Coaching",
          "Tenant Association Formation & Rent Board Advocacy",
          "Wage-Theft & Retaliation Rapid-Response Support",
          "Strike Solidarity Pantry & Picket-Line Logistics"
        ],
        category_keys: %w[labor advocacy social_justice housing employment political_education],
        items: [
          {
            display_order: 1,
            category_key: "employment",
            category_chip: "🛠️ EMPLOYMENT",
            title: "Know-Your-Rights Worker & Tenant Organizing Handbook + Bilingual Flyer Kit",
            dietary_and_safety_tags: "Workplace Safety Cards, Rent Board Forms & Door-Hanger Bundle",
            yield_summary: "Yield: Block/Workplace Organizing Outreach Pack • High Stock",
            stock_quantity: 45,
            weight_lbs: 1.0,
            interaction_mode: "add_share",
            cta_label: "+ Add Kit",
            basket_item_name: "Worker & Tenant Know-Your-Rights Handbook Kit",
            basket_hub_label: "Employment • Labor & Tenants Center"
          }
        ]
      },
      {
        slug: "interfaith-sanctuary",
        display_order: 7,
        badge_label: "SANCTUARY & FAITH",
        member_audit_score: 4.95,
        title: "East Oakland Interfaith Sanctuary & Sacred Commons Network",
        short_name: "Interfaith Sanctuary",
        categories_summary: "Faith, Social Justice, Advocacy, Mutual Aid & Food",
        distance_miles: 1.1,
        address: "6420 Foothill Blvd, Oakland, CA",
        lat: 37.7704,
        lng: -122.1922,
        ein_number: "94-8263342",
        surplus_nourishment_lbs_monthly: 380,
        staff_hours_reclaimed_weekly: 12.5,
        node_code: "#OAK-01",
        description: "Multi-faith sanctuary coalition uniting churches, mosques, synagogues, and spiritual circles around warm shared meals, immigrant accompaniment, grief support, and housing justice.",
        governance_model: "Interfaith Lay & Clergy Stewardship Circle",
        hours_summary: "Daily Sanctuary Desk • Sun Supper 5:00 PM",
        contact_channel: "sanctuary@sacredcommonsoak.org • #OAK-01 Inbox",
        languages_spoken: ["English", "Español", "Arabic", "Cantonese"],
        accessibility_features: ["ADA Sanctuary Ramp", "Halal & Vegan Kitchen", "Quiet Reflection Room", "All-Faith Welcome"],
        community_services: [
          "Sunday Sacred Commons Hot Family Supper",
          "Immigrant Sanctuary & Court Accompaniment Network",
          "Grief, Bereavement & Spiritual Care Listening Circles",
          "Faith-Based Housing Justice & Tenant Advocacy"
        ],
        category_keys: %w[faith social_justice advocacy mutual_aid food mental_health],
        items: [
          {
            display_order: 1,
            category_key: "food",
            category_chip: "🍎 FOOD",
            title: "Interfaith Sacred Commons Warm Family Supper & Pantry Care Box (Halal/Vegan)",
            dietary_and_safety_tags: "Halal, Vegan & Nut-Free • Hot Stew, Rice, Bread & Tea",
            yield_summary: "Yield: 6–8 Warm Family Servings + Dry Staples • Sunday/Weekday",
            stock_quantity: 28,
            meals_count: 8,
            weight_lbs: 9.0,
            interaction_mode: "add_share",
            cta_label: "+ Add Supper",
            basket_item_name: "Interfaith Sacred Commons Warm Supper Box",
            basket_hub_label: "Food • Interfaith Sanctuary"
          }
        ]
      }
    ]

    hubs_data.each_with_object({}) do |h_data, memo|
      items = h_data.delete(:items)
      lat = h_data.delete(:lat)
      lng = h_data.delete(:lng)

      hub = Hub.find_or_initialize_by(slug: h_data[:slug])
      hub.assign_attributes(
        h_data.merge(
          partner_organization: partners[h_data[:slug]],
          node_code: h_data[:node_code] || "#OAK-01",
          subtitle: "#{h_data[:categories_summary]} • #{h_data[:distance_miles]} mi away",
          verification_status: "verified",
          coordinates: ApplicationRecord.point_from_lat_lng(lat, lng)
        )
      )
      hub.save!

      items.each do |i_data|
        item = ServiceItem.find_or_initialize_by(hub: hub, category_key: i_data[:category_key], title: i_data[:title])
        item.assign_attributes(
          i_data.merge(
            created_by: elena,
            pickup_coordinates: ApplicationRecord.point_from_lat_lng(lat, lng),
            state: "available"
          )
        )
        item.save!
      end

      memo[hub.slug] = hub
    end
  end

  def seed_pending_partner_hub!(partners)
    hub = Hub.find_or_initialize_by(slug: "fruitvale-senior-lunch")
    hub.assign_attributes(
      partner_organization: partners["fruitvale-senior-lunch"],
      node_code: "#OAK-01",
      title: "Fruitvale Senior Lunch Project (Pending 501c3)",
      short_name: "Fruitvale Senior Lunch",
      subtitle: "Submitted Oct 28 • EIN: 94-7728190",
      categories_summary: "Food & Senior Care",
      distance_miles: 1.4,
      badge_label: "PENDING 501C3",
      member_audit_score: 5.0,
      address: "3410 E 14th St, Oakland, CA",
      coordinates: ApplicationRecord.point_from_lat_lng(37.7745, -122.2220),
      ein_number: "94-7728190",
      verification_status: "pending",
      category_keys: %w[food mutual_aid],
      display_order: 99
    )
    hub.save!
  end

  def seed_basket_and_deliveries!(users, hubs)
    rosa = users["rosa@oakland-node.org"]
    marcus = users["marcus@oakland-node.org"]

    basket = CareBasket.find_or_initialize_by(user: rosa, routing_node_code: "#OAK-01", state: "open")
    basket.assign_attributes(
      bring_up_porch_steps: true,
      wait_60s_at_door: true,
      access_principle: "UNCONDITIONAL SOLIDARITY"
    )
    basket.save!

    collards_item = ServiceItem.find_by(category_key: "food")
    masks_item = ServiceItem.find_by(category_key: "health")

    [
      {
        service_item: collards_item,
        item_name: "Organic Collard Greens, Kale & Grain Box",
        hub_label: "East Oakland Hub",
        badge_summary: "Food • 39 Meals",
        stepper_key: "collards",
        quantity: 1,
        meals_count: 39,
        weight_lbs: 28.0,
        protective_gear_count: 0
      },
      {
        service_item: masks_item,
        item_name: "N95 Particulate Respirator Masks (20-Pack)",
        hub_label: "West County Hub",
        badge_summary: "Health • 20 Masks",
        stepper_key: "masks",
        quantity: 1,
        meals_count: 0,
        weight_lbs: 1.0,
        protective_gear_count: 20
      }
    ].each do |line|
      row = basket.care_basket_items.find_or_initialize_by(item_name: line[:item_name])
      row.assign_attributes(line)
      row.save!
    end
    basket.recalculate_ledger!

    delivery1 = Delivery.find_or_initialize_by(batch_code: "BATCH #OAK-409")
    delivery1.assign_attributes(
      care_basket: basket,
      user: rosa,
      volunteer: marcus,
      assigned_volunteer_name: "Marcus Vance",
      assigned_loop_key: "east_oakland",
      shift_code: "SHIFT #OAK-409",
      route_title: "Deep East Oakland → Fruitvale Loop",
      window_headline: "Window: 2:35 PM – 2:50 PM (2 Stops Away)",
      expanded_window_title: "Arriving Today, 2:35 PM – 2:50 PM",
      expanded_stops_away: "● Your household is 2 stops away (Stop #3 of 4 on Volunteer Marcus's route)",
      narrowed: false,
      bring_up_porch_steps: true,
      wait_60s_at_door: true,
      handoff_instructions: "Handoff: Walk up 4 porch steps & wait 60s",
      dropoff_block_label: "1400 Block of 62nd Ave",
      dropoff_coordinates: ApplicationRecord.point_from_lat_lng(37.7685, -122.1960),
      total_duration_minutes: 42,
      total_distance_miles: 4.6,
      osrm_polyline: OsrmRoutingService::DEFAULT_POLYLINE,
      osrm_maneuvers: OsrmRoutingService::OFFLINE_MANEUVER_STEPS,
      milestone_step: 2,
      crates_staged_at_ramp: true,
      state: "hubs_loaded"
    )
    delivery1.save!

    stops = [
      {
        stop_number: 1,
        stop_type: "pickup",
        hub: hubs["east-oakland"],
        partner_organization: hubs["east-oakland"]&.partner_organization,
        title: "East Oakland Collective Pantry",
        subtitle: "7800 MacArthur Blvd • 4 Crates Loaded",
        address_label: "7800 MacArthur Blvd",
        manifest_summary: "Crates loaded • Window set to 2:35–2:50 PM",
        parcel_summary: "Pull from Shelf: 4x Produce Bundles, 2x Staple Grain Boxes",
        items_manifest: [{ "item_name" => "Organic Collard Greens, Kale & Grain Box", "quantity" => 1 }],
        partner_staged: true,
        partner_staged_at: Time.current - 20.minutes,
        confirmed_badge_text: "✓ Confirmed 2:12 PM",
        scheduled_window: "2:12 PM",
        confirmed_at: Time.current - 15.minutes,
        lat: 37.7651,
        lng: -122.1755,
        state: "confirmed"
      },
      {
        stop_number: 2,
        stop_type: "pickup",
        hub: hubs["west-county"],
        partner_organization: hubs["west-county"]&.partner_organization,
        title: "West County Mutual Aid Care Hub",
        subtitle: "3115 San Pablo Ave (By 2:30 PM)",
        address_label: "3115 San Pablo Ave",
        manifest_summary: "Consolidating N95 masks • Confirmation narrows your window",
        parcel_summary: "📦 2 sealed medical/hygiene parcels (N95 Masks & Care Kits)",
        items_manifest: [{ "item_name" => "N95 Particulate Respirator Masks (20-Pack)", "quantity" => 1 }],
        partner_staged: true,
        partner_staged_at: Time.current - 10.minutes,
        window_recalc_note: "📝 Confirming pickup recalculates and narrows Stop #3's arrival window.",
        button_label: "✓ Confirm Pickup",
        scheduled_window: "EST. 2:26 PM",
        lat: 37.8215,
        lng: -122.2769,
        state: "pending"
      },
      {
        stop_number: 3,
        stop_type: "dropoff",
        hub: nil,
        partner_organization: nil,
        title: "Member Household • 1400 Block of 62nd Ave",
        subtitle: "Handoff: Walk up 4 porch steps & wait 60s at door",
        address_label: "1400 Block of 62nd Ave",
        handoff_note: "Handoff: Walk up 4 porch steps & wait 60s",
        button_label: "✓ Confirm Delivery",
        scheduled_window: "2:35–2:50 PM",
        lat: 37.7685,
        lng: -122.1960,
        state: "pending"
      }
    ]

    stops.each do |s|
      lat = s.delete(:lat)
      lng = s.delete(:lng)
      stop = delivery1.route_stops.find_or_initialize_by(stop_number: s[:stop_number])
      stop.assign_attributes(s.merge(coordinates: ApplicationRecord.point_from_lat_lng(lat, lng)))
      stop.save!
    end

    delivery2 = Delivery.find_or_initialize_by(batch_code: "BATCH-OAK-412")
    delivery2.assign_attributes(
      user: rosa,
      volunteer: nil,
      assigned_volunteer_name: "Elena R.",
      assigned_loop_key: "fruitvale",
      shift_code: "SHIFT #OAK-412",
      route_title: "Fruitvale & San Antonio Community Loop",
      window_headline: "Pickup at 3:15 PM • Serving 7 neighborhood households in this loop",
      handoff_instructions: "Pull from Shelf: 6x Produce Bundles, 5x Sourdough Loaves, 3x Grain Boxes",
      dropoff_block_label: "Fruitvale & San Antonio Loop",
      dropoff_coordinates: ApplicationRecord.point_from_lat_lng(37.7756, -122.2241),
      total_duration_minutes: 55,
      total_distance_miles: 5.4,
      milestone_step: 1,
      crates_staged_at_ramp: false,
      state: "awaiting_partner_staging"
    )
    delivery2.save!

    fruitvale_stop = delivery2.route_stops.find_or_initialize_by(stop_number: 1)
    fruitvale_stop.assign_attributes(
      stop_type: "pickup",
      hub: hubs["fruitvale"],
      partner_organization: hubs["fruitvale"]&.partner_organization,
      title: "Fruitvale Legal, Housing, Veterans & Civic Resource Hub",
      subtitle: "3301 E 12th St • Community Desk",
      address_label: "3301 E 12th St",
      parcel_summary: "Pull from Shelf: 6x Produce Bundles, 5x Sourdough Loaves, 3x Grain Boxes",
      items_manifest: [{ "item_name" => "Emergency Rent Relief & Habitability Care Kit", "quantity" => 2 }],
      partner_staged: false,
      scheduled_window: "3:15 PM",
      coordinates: ApplicationRecord.point_from_lat_lng(37.7756, -122.2241),
      state: "pending"
    )
    fruitvale_stop.save!

    fruitvale_drop = delivery2.route_stops.find_or_initialize_by(stop_number: 2)
    fruitvale_drop.assign_attributes(
      stop_type: "dropoff",
      title: "Fruitvale Neighbor Households (7 Homes)",
      subtitle: "Handoff: Porch dropoff & knock twice",
      address_label: "3300 Block of E 12th St",
      handoff_note: "Handoff: Porch dropoff & knock twice",
      scheduled_window: "3:30–3:55 PM",
      coordinates: ApplicationRecord.point_from_lat_lng(37.7756, -122.2241),
      state: "pending"
    )
    fruitvale_drop.save!
  end

  def seed_timebank_shifts!(users)
    marcus = users["marcus@oakland-node.org"]

    [
      {
        shift_code: "oak-409",
        shift_title: "Thu 2:00 PM • East Oakland Loop",
        pickup_address: "Pickup at 7800 MacArthur Blvd • 4 Households (4.6 mi)",
        loop_key: "east_oakland",
        covered_hub_slugs: %w[east-oakland west-county interfaith-sanctuary],
        households_count: 4,
        distance_miles: 4.6,
        transport_mode: "walking_bicycle_vehicle",
        hours_contributed: 2.0,
        node_code: "#OAK-01",
        user: marcus,
        state: "claimed"
      },
      {
        shift_code: "oak-415",
        shift_title: "Sat 10:00 AM • Fruitvale & San Antonio Loop",
        pickup_address: "Pickup at 3301 E 12th St • 5 Households (2.1 mi)",
        loop_key: "fruitvale",
        covered_hub_slugs: %w[fruitvale san-antonio fruitvale-senior-lunch east-bay-pop-ed oakland-labor-advocacy],
        households_count: 5,
        distance_miles: 2.1,
        transport_mode: "walking_bicycle_vehicle",
        hours_contributed: 2.5,
        node_code: "#OAK-01",
        user: nil,
        state: "open"
      }
    ].each do |attrs|
      entry = TimebankEntry.find_or_initialize_by(shift_code: attrs[:shift_code])
      entry.assign_attributes(attrs)
      entry.save!
    end
  end

  def seed_calendar_events!(hubs, users)
    elena = users["elena@eastoaklandpantry.org"]

    events = [
      {
        display_order: 1,
        hub: hubs["east-oakland"],
        day_label: "Tue Nov 3",
        org_slug: "east_oakland",
        topic_key: "food",
        lat: 37.7651,
        lng: -122.1755,
        location: "7800 MacArthur Blvd",
        keywords: "food garden seed swap hot meal dinner east oakland collective pantry",
        category_chip: "🍎 FOOD & 🌱 GARDEN",
        date_time_badge: "Tue Nov 3 • 4:00 PM – 7:00 PM",
        start_time: Time.utc(2026, 11, 3, 16, 0),
        end_time: Time.utc(2026, 11, 3, 19, 0),
        title: "Community Harvest Dinner & Winter Seed/Compost Swap",
        host_sub: "Hosted by: East Oakland Collective Pantry • 📍 7800 MacArthur Blvd (1.2 mi)",
        description: "Hot plantain & black bean dinner served to all neighbors, plus winter brassica seedlings, soil testing, and take-home produce boxes.",
        accessibility_badge: "✓ Childcare Space • ✓ ADA Ramp • 42 / 80 Spots Registered",
        rsvp_label: "+ RSVP on Local Node",
        rsvp_title: "Community Harvest Dinner & Seed Swap",
        secondary_action_type: "delivery_box",
        secondary_label: "🚚 Request Event Box Delivery",
        secondary_payload_title: "Harvest Dinner & Seed Swap Home Delivery Box",
        secondary_hub_label: "Calendar Event • East Oakland Hub",
        available_slots: 80
      },
      {
        display_order: 2,
        hub: hubs["fruitvale"],
        day_label: "Thu Nov 5",
        org_slug: "fruitvale",
        topic_key: "legal",
        lat: 37.7756,
        lng: -122.2241,
        location: "3301 E 12th St",
        keywords: "legal aid housing eviction defense calfresh social services veteran clinic fruitvale",
        category_chip: "⚖️ LEGAL AID • 🏠 HOUSING • 🎖️ VETERANS",
        date_time_badge: "Thu Nov 5 • 1:00 PM – 5:00 PM",
        start_time: Time.utc(2026, 11, 5, 13, 0),
        end_time: Time.utc(2026, 11, 5, 17, 0),
        title: "Tenant Eviction Defense, CalFresh & Veterans VA Claim Clinic",
        host_sub: "Hosted by: Fruitvale Legal & Civic Hub • 📍 3301 E 12th St / Hybrid (1.5 mi)",
        description: "1-on-1 licensed housing attorneys, accredited VA disability representatives, and bilingual CalFresh/Medi-Cal/LIHEAP enrollment navigators.",
        accessibility_badge: "✓ Español / Mam / Vietnamese Interpretation • 19 / 40 Slots Open",
        rsvp_label: "+ Reserve Clinic Slot",
        rsvp_title: "Tenant Legal, CalFresh & VA Clinic",
        secondary_action_type: "ai_paperwork",
        secondary_label: "🧭 Pre-Fill Clinic Forms",
        secondary_payload_title: "Legal Aid Eviction Defense & Expungement Intake",
        secondary_hub_label: "Fruitvale Hub",
        available_slots: 40
      },
      {
        display_order: 3,
        hub: hubs["west-county"],
        day_label: "Sat Nov 7",
        org_slug: "west_county",
        topic_key: "health",
        lat: 37.8215,
        lng: -122.2769,
        location: "3115 San Pablo Ave",
        keywords: "health medical mental health public safety narcan blood pressure walker clinic west county",
        category_chip: "🩺 MEDICAL • 🧠 MENTAL HEALTH • 🛟 SAFETY",
        date_time_badge: "Sat Nov 7 • 10:00 AM – 2:00 PM",
        start_time: Time.utc(2026, 11, 7, 10, 0),
        end_time: Time.utc(2026, 11, 7, 14, 0),
        title: "Street Medicine, Mobility Walker Fitting & Narcan Harm-Reduction Fair",
        host_sub: "Hosted by: West County Health Sanctuary • 📍 3115 San Pablo Ave (2.4 mi)",
        description: "No-cost blood pressure & glucose screenings, custom ADA walker/cane fittings, somatic trauma healing circles, and N95 + Narcan distribution.",
        accessibility_badge: "✓ Outdoor / HEPA Filtered • ✓ Fragrance-Free Zone • Open Walk-In",
        rsvp_label: "+ RSVP on Local Node",
        rsvp_title: "Street Medicine & Mobility Fitting Fair",
        secondary_action_type: "delivery_box",
        secondary_label: "🚚 Deliver Care Kit Home",
        secondary_payload_title: "Medical Mobility & Harm-Reduction Care Pack",
        secondary_hub_label: "Calendar Event • West County Sanctuary",
        available_slots: 100
      },
      {
        display_order: 4,
        hub: hubs["san-antonio"],
        day_label: "Sat Nov 7",
        org_slug: "san_antonio",
        topic_key: "youth",
        lat: 37.7854,
        lng: -122.2385,
        location: "2200 Foothill Blvd",
        keywords: "arts youth services education employment union apprenticeship screenprinting laptop san antonio",
        category_chip: "🎨 ARTS • 🎒 YOUTH • 🛠️ EMPLOYMENT • 📚 EDUCATION",
        date_time_badge: "Sat Nov 7 • 1:00 PM – 5:00 PM",
        start_time: Time.utc(2026, 11, 7, 13, 0),
        end_time: Time.utc(2026, 11, 7, 17, 0),
        title: "Union Apprenticeship Expo, Linux Laptop Lab & Youth Screenprinting Jam",
        host_sub: "Hosted by: San Antonio Worker & Youth Center • 📍 2200 Foothill Blvd (1.8 mi)",
        description: "Meet union building trades coordinators, pick up OSHA-10 work boots, get a refurbished Linux laptop configured, and join the youth poster workshop.",
        accessibility_badge: "✓ Youth Childcare & Playroom • ✓ Certificate of Attendance",
        rsvp_label: "+ RSVP on Local Node",
        rsvp_title: "Union Expo, Laptop Lab & Youth Arts Jam",
        secondary_action_type: "delivery_box",
        secondary_label: "🚚 Request Kit Delivery",
        secondary_payload_title: "Apprenticeship PPE & Youth Art Kit",
        secondary_hub_label: "Calendar Event • San Antonio Center",
        available_slots: 60
      },
      {
        display_order: 5,
        hub: hubs["east-oakland"],
        day_label: "Sun Nov 8",
        org_slug: "east_oakland",
        topic_key: "food",
        lat: 37.7582,
        lng: -122.1795,
        location: "Arroyo Viejo Park",
        keywords: "pets recreation mutual aid co-ops vet clinic dog cat kibble soccer park east oakland",
        category_chip: "🐾 PETS • ⚽ RECREATION • 🌻 CO-OPS",
        date_time_badge: "Sun Nov 8 • 11:00 AM – 3:00 PM",
        start_time: Time.utc(2026, 11, 8, 11, 0),
        end_time: Time.utc(2026, 11, 8, 15, 0),
        title: "Mobile Street Vet Clinic, Neighborhood Soccer & Worker Co-op Bake Share",
        host_sub: "Hosted by: East Oakland Commons & Co-op Network • 📍 Arroyo Viejo Park (0.9 mi)",
        description: "No-cost dog/cat vaccinations, microchipping, and 20lb kibble bags alongside all-ages pickup soccer, yoga in the park, and worker co-op sourdough bread.",
        accessibility_badge: "✓ Leash & Carrier Provided • ✓ All Ages Welcome",
        rsvp_label: "+ RSVP on Local Node",
        rsvp_title: "Mobile Street Vet & Park Recreation Day",
        secondary_action_type: "delivery_box",
        secondary_label: "🚚 Deliver Pet & Bread Kit",
        secondary_payload_title: "20lb Pet Kibble & Co-op Sourdough Share",
        secondary_hub_label: "Calendar Event • Arroyo Viejo Park",
        available_slots: 120
      },
      {
        display_order: 6,
        hub: hubs["fruitvale"],
        day_label: "Sun Nov 8",
        org_slug: "fruitvale",
        topic_key: "legal",
        lat: 37.7749,
        lng: -122.2248,
        location: "Fruitvale Plaza",
        keywords: "public sector social services city id clipper transit paratransit fruitvale",
        category_chip: "🏛️ PUBLIC SECTOR • 📋 SOCIAL SERVICES",
        date_time_badge: "Sun Nov 8 • 12:00 PM – 4:00 PM",
        start_time: Time.utc(2026, 11, 8, 12, 0),
        end_time: Time.utc(2026, 11, 8, 16, 0),
        title: "Mobile Municipal ID Card Printer & Clipper START / Paratransit Sign-Up",
        host_sub: "Hosted by: Fruitvale Civic Hub • 📍 Fruitvale Plaza (1.5 mi)",
        description: "On-the-spot photo and printing for official Oakland Municipal ID cards (fee waived) and instant activation of regional transit passes.",
        accessibility_badge: "✓ Same-Day Card Printing • ✓ Wheelchair Accessible Plaza",
        rsvp_label: "+ RSVP on Local Node",
        rsvp_title: "Mobile Municipal ID & Transit Enrollment",
        secondary_action_type: "ai_paperwork",
        secondary_label: "🧭 Prepare ID Waiver",
        secondary_payload_title: "Public Sector Municipal ID & Paratransit Waiver",
        secondary_hub_label: "Fruitvale Hub",
        available_slots: 90
      },
      {
        display_order: 7,
        hub: hubs["east-bay-pop-ed"],
        day_label: "Wed Nov 4",
        org_slug: "east_bay_pop_ed",
        topic_key: "political_education",
        lat: 37.7721,
        lng: -122.2152,
        location: "4120 International Blvd",
        keywords: "political education study circle zine library popular education organizing east bay pop ed",
        category_chip: "📖 POLITICAL EDUCATION • ✊ SOCIAL JUSTICE",
        date_time_badge: "Wed Nov 4 • 6:00 PM – 8:00 PM",
        start_time: Time.utc(2026, 11, 4, 18, 0),
        end_time: Time.utc(2026, 11, 4, 20, 0),
        title: "People's Political Economy Study Circle & Zine Press Night",
        host_sub: "Hosted by: East Bay Popular Education Collective • 📍 4120 International Blvd (1.3 mi)",
        description: "Bilingual reading circle on solidarity economics and mutual aid vs. charity, plus hands-on risograph zine printing and take-home readers.",
        accessibility_badge: "✓ Childcare Space • ✓ EN/ES Interpretation • Hybrid Link",
        rsvp_label: "+ RSVP on Local Node",
        rsvp_title: "Political Economy Study Circle & Zine Night",
        secondary_action_type: "delivery_box",
        secondary_label: "🚚 Deliver Study Reader",
        secondary_payload_title: "Political Economy Reader & Organizing Zine Pack",
        secondary_hub_label: "Education • East Bay Pop Ed",
        available_slots: 45
      },
      {
        display_order: 8,
        hub: hubs["oakland-labor-advocacy"],
        day_label: "Fri Nov 6",
        org_slug: "oakland_labor_advocacy",
        topic_key: "labor",
        lat: 37.8016,
        lng: -122.2533,
        location: "1918 Lakeshore Ave",
        keywords: "labor union tenants union wage theft advocacy social justice organizing assembly",
        category_chip: "⚒️ LABOR • 📣 ADVOCACY • ✊ SOCIAL JUSTICE",
        date_time_badge: "Fri Nov 6 • 5:30 PM – 8:00 PM",
        start_time: Time.utc(2026, 11, 6, 17, 30),
        end_time: Time.utc(2026, 11, 6, 20, 0),
        title: "Rank-and-File Organizing Assembly & Wage-Theft Clinic",
        host_sub: "Hosted by: Oakland Tenants Union & Labor Center • 📍 1918 Lakeshore Ave (2.1 mi)",
        description: "Workshop on workplace solidarity committees, tenant association formation, and 1-on-1 intake for unpaid wages or landlord retaliation.",
        accessibility_badge: "✓ Interpreter Hotline • ✓ Evening Childcare • Confidential Intake",
        rsvp_label: "+ Reserve Assembly Spot",
        rsvp_title: "Rank-and-File Assembly & Wage-Theft Clinic",
        secondary_action_type: "delivery_box",
        secondary_label: "🚚 Deliver Handbook Kit",
        secondary_payload_title: "Worker & Tenant Know-Your-Rights Handbook Kit",
        secondary_hub_label: "Employment • Labor & Tenants Center",
        available_slots: 70
      },
      {
        display_order: 9,
        hub: hubs["interfaith-sanctuary"],
        day_label: "Sun Nov 8",
        org_slug: "interfaith_sanctuary",
        topic_key: "faith",
        lat: 37.7704,
        lng: -122.1922,
        location: "6420 Foothill Blvd",
        keywords: "faith interfaith sanctuary vigil supper mutual aid social justice grief prayer",
        category_chip: "🕊️ FAITH • ✊ SOCIAL JUSTICE • 🍎 FOOD",
        date_time_badge: "Sun Nov 8 • 5:00 PM – 7:30 PM",
        start_time: Time.utc(2026, 11, 8, 17, 0),
        end_time: Time.utc(2026, 11, 8, 19, 30),
        title: "Interfaith Sacred Commons Supper & Sanctuary Vigil",
        host_sub: "Hosted by: Interfaith Sanctuary Network • 📍 6420 Foothill Blvd (1.1 mi)",
        description: "All-faith evening meal (halal and vegan), candlelit solidarity vigil for unhoused and immigrant neighbors, and grief-care listening circle.",
        accessibility_badge: "✓ ADA Sanctuary Ramp • ✓ Halal & Vegan • All-Faith Welcome",
        rsvp_label: "+ RSVP for Supper & Vigil",
        rsvp_title: "Interfaith Sacred Commons Supper & Vigil",
        secondary_action_type: "delivery_box",
        secondary_label: "🚚 Request Supper Box",
        secondary_payload_title: "Interfaith Sacred Commons Warm Supper Box",
        secondary_hub_label: "Food • Interfaith Sanctuary",
        available_slots: 90
      }
    ]

    events.each do |ev|
      lat = ev.delete(:lat)
      lng = ev.delete(:lng)
      record = CalendarEvent.find_or_initialize_by(title: ev[:title], day_label: ev[:day_label])
      record.assign_attributes(
        ev.merge(
          published_by: elena,
          coordinates: ApplicationRecord.point_from_lat_lng(lat, lng)
        )
      )
      record.save!
    end
  end

  def seed_organization_ratings!(hubs)
    ratings_by_slug = {
      "east-oakland" => [
        { reviewer_alias: "Rosa M.", score: 5, tags: ["Zero Means-Testing", "Welcoming & Respectful"], comment: "Always fresh collards, warm greetings, and zero intrusive paperwork." },
        { reviewer_alias: "Tomas G.", score: 5, tags: ["Reliable Goods/Services", "Accessible Space"], comment: "Porch delivery saved our week when my knee flared up. Truly neighbor-led." },
        { reviewer_alias: "Linnea C.", score: 4, tags: ["Welcoming & Respectful"], comment: "Great seed library and sourdough share; Saturday lines move quickly." }
      ],
      "west-county" => [
        { reviewer_alias: "Darnell W.", score: 5, tags: ["Accessible Space", "Welcoming & Respectful"], comment: "Fragrance-free HEPA setup makes it safe for immunocompromised neighbors." },
        { reviewer_alias: "Mei-Ling H.", score: 5, tags: ["Reliable Goods/Services", "Zero Means-Testing"], comment: "Picked up a mobility walker and N95 kit with compassionate care." }
      ],
      "fruitvale" => [
        { reviewer_alias: "Mateo R.", score: 5, tags: ["Strong Organizing", "Welcoming & Respectful"], comment: "Mam and Spanish interpretation during eviction defense intake changed everything." },
        { reviewer_alias: "Tanya B.", score: 5, tags: ["Reliable Goods/Services"], comment: "Walked out with my CalFresh packet and VA DD-214 request fully prepped." }
      ],
      "san-antonio" => [
        { reviewer_alias: "Nadia A.", score: 5, tags: ["Strong Organizing", "Accessible Space"], comment: "Refurbished Linux laptop lab and union prep workshop helped my brother land an apprenticeship." },
        { reviewer_alias: "Devon K.", score: 5, tags: ["Welcoming & Respectful"], comment: "Kids loved the screenprinting jam while parents met trade organizers." }
      ],
      "east-bay-pop-ed" => [
        { reviewer_alias: "Camila S.", score: 5, tags: ["Strong Organizing", "Welcoming & Respectful"], comment: "Best bilingual study circle in East Oakland—sharp discussions and free childcare." },
        { reviewer_alias: "Jules P.", score: 5, tags: ["Zero Means-Testing", "Accessible Space"], comment: "Loved the lending library and audio zine options for night-shift workers." }
      ],
      "oakland-labor-advocacy" => [
        { reviewer_alias: "Hector L.", score: 5, tags: ["Strong Organizing", "Reliable Goods/Services"], comment: "Helped our building form a tenant council and win emergency heating repairs." },
        { reviewer_alias: "Priya N.", score: 4, tags: ["Strong Organizing"], comment: "Thorough wage-theft clinic with practical know-your-rights packets." }
      ],
      "interfaith-sanctuary" => [
        { reviewer_alias: "Fatima Z.", score: 5, tags: ["Welcoming & Respectful", "Zero Means-Testing"], comment: "Truly sacred hospitality—delicious halal vegan supper and genuine community." },
        { reviewer_alias: "Rev. Caleb O.", score: 5, tags: ["Accessible Space", "Strong Organizing"], comment: "Steadfast accompaniment network connecting congregations around housing justice." }
      ]
    }

    ratings_by_slug.each do |slug, rows|
      hub = hubs[slug]
      next unless hub

      rows.each do |attrs|
        rating = OrganizationRating.find_or_initialize_by(hub: hub, reviewer_alias: attrs[:reviewer_alias])
        rating.assign_attributes(attrs.merge(node_code: hub.node_code))
        rating.save!
      end
      hub.recalculate_audit_score!
    end
  end

  def seed_governance_proposals!
    proposals = [
      {
        reference_code: "COMMON NEED PROPOSALS • #206",
        scope_type: "local_member",
        title: "East Oakland Local Node Routing Standard",
        body: "Maintain local data sovereignty on East Oakland server instance while federating aggregate nourishment impact up to The Common Need network.",
        quorum_label: "Quorum: 96% Met",
        support_votes_count: 412,
        oppose_votes_count: 14,
        node_code: "#OAK-01",
        state: "open"
      },
      {
        reference_code: "LOCAL BALLOT #OAK-09",
        scope_type: "local_node",
        title: "Expand East Oakland Delivery Radius to 90th Ave",
        body: "Proposal to extend volunteer courier batch routes eastward to cover senior housing complexes along International Blvd.",
        quorum_label: "Quorum: 92% Met",
        support_votes_count: 289,
        oppose_votes_count: 19,
        node_code: "#OAK-01",
        state: "open"
      },
      {
        reference_code: "COMMON NEED PROPOSALS • #NET-88",
        scope_type: "network_federation",
        title: "Inter-Node Solidarity & Emergency Grain Reserve Protocol",
        body: "Mandate that federated nodes with >20% monthly staple surplus automatically pledge 5% to a regional rapid-response pool.",
        quorum_label: "14/14 NODES VOTING",
        support_votes_count: 3842,
        oppose_votes_count: 245,
        node_code: "#NET-00",
        state: "open"
      }
    ]

    proposals.each do |attrs|
      prop = GovernanceProposal.find_or_initialize_by(reference_code: attrs[:reference_code])
      prop.assign_attributes(attrs)
      prop.save!
    end
  end

  def seed_moderation_flags!
    flag = ModerationFlag.find_or_initialize_by(title: "Flagged Review on West County Pharmacy")
    flag.assign_attributes(
      reason: "Reported as incorrect address tag by courier",
      reported_by_role: "volunteer",
      status: "open",
      node_code: "#OAK-01"
    )
    flag.save!
  end

  def seed_federated_nodes_and_requests!
    nodes = [
      {
        node_code: "#OAK-01",
        name: "East Oakland Node",
        domain: "eastoakland.commonneed.org",
        deployment_mode: "Standalone Sovereign Docker",
        osrm_region: "Bay Area / NorCal OSRM",
        federation_peer_token: "peer-oak-01-sovereign",
        active_hubs_count: 4,
        households_served_monthly: 312,
        shift_fill_rate_pct: 94.2,
        surplus_rescued_lbs: 1840,
        latency_ms: 18,
        household_pii_bytes_on_hub: 0,
        state: "healthy"
      },
      {
        node_code: "#BER-04",
        name: "Berkeley & North County Cooperative Node",
        domain: "berkeley.commonneed.org",
        deployment_mode: "Standalone Sovereign Docker",
        osrm_region: "Bay Area / NorCal OSRM",
        federation_peer_token: "peer-ber-04-sovereign",
        active_hubs_count: 5,
        households_served_monthly: 380,
        shift_fill_rate_pct: 96.1,
        surplus_rescued_lbs: 2150,
        latency_ms: 21,
        household_pii_bytes_on_hub: 0,
        state: "healthy"
      },
      {
        node_code: "#RCH-03",
        name: "Richmond / West County Node",
        domain: "richmond.commonneed.org",
        deployment_mode: "Standalone Sovereign Docker",
        osrm_region: "Bay Area / NorCal OSRM",
        federation_peer_token: "peer-rch-03-sovereign",
        active_hubs_count: 3,
        households_served_monthly: 275,
        shift_fill_rate_pct: 93.8,
        surplus_rescued_lbs: 1420,
        latency_ms: 24,
        household_pii_bytes_on_hub: 0,
        state: "healthy"
      }
    ]

    nodes.each do |attrs|
      node = FederatedNode.find_or_initialize_by(node_code: attrs[:node_code])
      node.assign_attributes(attrs.merge(last_synced_at: Time.current))
      node.save!
    end

    req = InterNodeRequest.find_or_initialize_by(request_code: "REQ #401")
    req.assign_attributes(
      requesting_node_code: "#RCH-03",
      requesting_node_name: "Richmond / West County Node (#RCH-03)",
      source_node_codes: ["#OAK-01", "#BER-04"],
      request_type: "surplus",
      priority: "HIGH PRIORITY",
      need_summary: "Requesting 400 N95 Masks & 20 Staple Grain Boxes routed from neighboring East Oakland (#OAK-01) and Berkeley (#BER-04) surplus reserves.",
      state: "open"
    )
    req.save!
  end
end

CommonNeedSeeder.run! if defined?(Rails) && Rails.respond_to?(:application)
