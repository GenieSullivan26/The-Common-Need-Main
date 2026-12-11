# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Domain Models", type: :model do
  describe PartnerOrganization do
    it "validates EIN format and transitions verification_status enum (pending -> verified -> suspended)" do
      admin = User.create!(email_address: "verifier@oakland-node.org", name: "Admin", password: "solidarity-oak-01", roles: %w[member local_node_admin])
      org = PartnerOrganization.create!(
        name: "Fruitvale Senior Lunch Project",
        ein_number: "94-7728190",
        hub_address: "3410 E 14th St, Oakland, CA",
        collective_charter_accepted: true
      )

      expect(org).to be_pending
      org.verify!(by: admin)
      expect(org.reload).to be_verified
      expect(org.verified_by).to eq(admin)
      expect(org.verified_at).to be_present

      org.suspend!
      expect(org.reload).to be_suspended
    end

    it "rejects malformed EIN numbers" do
      org = PartnerOrganization.new(
        name: "Invalid Org",
        ein_number: "BAD-EIN",
        hub_address: "123 Main St",
        collective_charter_accepted: true
      )
      expect(org).not_to be_valid
      expect(org.errors[:ein_number]).to be_present
    end
  end

  describe CareBasket do
    it "enforces Zero-Means-Testing and recalculates meals, masks, and weight" do
      basket = CareBasket.create!(routing_node_code: "#OAK-01")
      basket.care_basket_items.create!(item_name: "Organic Collard Greens", quantity: 1, meals_count: 39, weight_lbs: 28.0)
      basket.care_basket_items.create!(item_name: "N95 Masks (20-Pack)", quantity: 1, protective_gear_count: 20, weight_lbs: 1.0)

      expect(basket.reload.total_meals).to eq(39)
      expect(basket.total_protective_items).to eq(20)
      expect(basket.total_weight_lbs.to_f).to eq(29.0)
      expect(basket.handoff_summary).to eq("Handoff: Walk up 4 porch steps & wait 60s")
    end
  end

  describe Delivery do
    it "narrows Stop #3 window from 2:35-2:50 PM to 2:38-2:45 PM when Stop #2 is confirmed" do
      delivery = Delivery.create!(batch_code: "BATCH #OAK-TEST")
      stop2 = delivery.route_stops.create!(stop_number: 2, stop_type: "pickup", title: "West County Sanctuary")
      stop3 = delivery.route_stops.create!(stop_number: 3, stop_type: "dropoff", title: "Member Household")

      stop2.confirm!
      expect(delivery.reload.narrowed).to be(true)
      expect(delivery.milestone_step).to eq(3)
      expect(delivery.window_headline).to include("2:38 PM – 2:45 PM")
      expect(stop3.reload.scheduled_window).to eq("2:38–2:45 PM")
    end
  end

  describe FederatedNode do
    it "strictly enforces household_pii_bytes_on_hub == 0" do
      invalid_node = FederatedNode.new(
        node_code: "#BAD-99",
        name: "Bad Node",
        domain: "bad.commonneed.org",
        household_pii_bytes_on_hub: 128
      )
      expect(invalid_node).not_to be_valid
      expect(invalid_node.errors[:household_pii_bytes_on_hub]).to be_present
    end
  end

  describe GovernanceProposal do
    it "enforces 1-Member-1-Vote uniqueness while supporting vote changes" do
      user = User.create!(email_address: "voter@oakland-node.org", name: "Voter", password: "solidarity-oak-01")
      proposal = GovernanceProposal.create!(
        reference_code: "COMMON NEED PROPOSALS • #TEST",
        scope_type: "local_member",
        title: "Test Proposal",
        body: "Test body"
      )

      proposal.cast_vote!(user: user, direction: "support")
      expect(proposal.reload.support_votes_count).to eq(1)

      proposal.cast_vote!(user: user, direction: "support")
      expect(proposal.reload.support_votes_count).to eq(1)

      proposal.cast_vote!(user: user, direction: "oppose")
      expect(proposal.reload.support_votes_count).to eq(0)
      expect(proposal.oppose_votes_count).to eq(1)
    end
  end
end
