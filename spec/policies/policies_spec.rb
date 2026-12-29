# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Pundit Policies" do
  let(:member) { User.create!(email_address: "m@oakland-node.org", name: "Member", password: "solidarity-oak-01", roles: %w[member]) }
  let(:volunteer) { User.create!(email_address: "v@oakland-node.org", name: "Volunteer", password: "solidarity-oak-01", roles: %w[member volunteer]) }
  let(:unverified_partner) { User.create!(email_address: "up@oakland-node.org", name: "Pending Partner", password: "solidarity-oak-01", roles: %w[member partner]) }
  let(:verified_partner) do
    u = User.create!(email_address: "vp@oakland-node.org", name: "Verified Partner", password: "solidarity-oak-01", roles: %w[member partner])
    PartnerOrganization.create!(name: "Verified Hub", ein_number: "94-1111111", hub_address: "7800 MacArthur Blvd", collective_charter_accepted: true, verification_status: :verified, owner: u)
    u
  end
  let(:node_admin) { User.create!(email_address: "a@oakland-node.org", name: "Node Admin", password: "solidarity-oak-01", roles: %w[member local_node_admin]) }
  let(:fed_admin) { User.create!(email_address: "f@commonneed.org", name: "Fed Admin", password: "solidarity-oak-01", roles: %w[member federation_admin]) }

  it "grants unconditional access to Member catalog, basket, calendar, and voting without login" do
    expect(CareBasketPolicy.new(nil, CareBasket.new).checkout?).to be(true)
    expect(ServiceItemPolicy.new(nil, ServiceItem).index?).to be(true)
    expect(CalendarEventPolicy.new(nil, CalendarEvent).rsvp?).to be(true)
    expect(GovernanceProposalPolicy.new(nil, GovernanceProposal).vote?).to be(true)
    expect(HubPolicy.new(nil, Hub).index?).to be(true)
    expect(HubPolicy.new(nil, Hub.new).show?).to be(true)
    expect(HubPolicy.new(nil, Hub.new).rate?).to be(true)
    expect(OrganizationRatingPolicy.new(nil, OrganizationRating.new).index?).to be(true)
    expect(OrganizationRatingPolicy.new(nil, OrganizationRating.new).create?).to be(true)
  end

  it "gates Volunteer actions to authenticated volunteers" do
    expect(DeliveryPolicy.new(nil, Delivery.new).confirm_stop?).to be(false)
    expect(DeliveryPolicy.new(member, Delivery.new).confirm_stop?).to be(false)
    expect(DeliveryPolicy.new(volunteer, Delivery.new).confirm_stop?).to be(true)
    expect(TimebankEntryPolicy.new(volunteer, TimebankEntry.new).claim?).to be(true)
  end

  it "gates Partner actions behind verified PartnerOrganization status" do
    expect(ServiceItemPolicy.new(unverified_partner, ServiceItem).create?).to be(false)
    expect(CalendarEventPolicy.new(unverified_partner, CalendarEvent).create?).to be(false)
    expect(ServiceItemPolicy.new(verified_partner, ServiceItem).create?).to be(true)
    expect(CalendarEventPolicy.new(verified_partner, CalendarEvent).create?).to be(true)
    expect(OrganizingHubPolicy.new(verified_partner, :organizing_hub).create_cohort?).to be(true)
  end

  it "gates Local Node Admin, Federation Hub, and Mission Control /admin/jobs strictly to node/federation admins" do
    expect(AdminJobsPolicy.new(nil, :admin_jobs).access?).to be(false)
    expect(AdminJobsPolicy.new(member, :admin_jobs).access?).to be(false)
    expect(AdminJobsPolicy.new(verified_partner, :admin_jobs).access?).to be(false)
    expect(AdminJobsPolicy.new(node_admin, :admin_jobs).access?).to be(true)
    expect(AdminJobsPolicy.new(fed_admin, :admin_jobs).access?).to be(true)
    expect(PartnerOrganizationPolicy.new(node_admin, PartnerOrganization).approve?).to be(true)
    expect(FederatedNodePolicy.new(fed_admin, FederatedNode).create?).to be(true)
  end
end
