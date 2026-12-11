# frozen_string_literal: true

class CreateCalendarEventsAndRsvps < ActiveRecord::Migration[8.0]
  def change
    create_table :calendar_events do |t|
      t.references :hub, foreign_key: true
      t.references :published_by, foreign_key: { to_table: :users }
      t.string :day_label, null: false
      t.string :date_time_badge, null: false
      t.datetime :start_time
      t.datetime :end_time
      t.string :org_slug, null: false
      t.string :topic_key, null: false
      t.string :category_chip, null: false
      t.string :title, null: false
      t.string :host_sub, null: false
      t.string :location, null: false
      t.text :description, null: false
      t.string :accessibility_badge
      t.text :keywords
      t.string :rsvp_label, null: false, default: "+ RSVP on Local Node"
      t.string :rsvp_title, null: false
      t.string :secondary_action_type, null: false, default: "delivery_box"
      t.string :secondary_label, null: false, default: "🚚 Request Event Box Delivery"
      t.string :secondary_payload_title
      t.string :secondary_hub_label
      t.integer :available_slots, null: false, default: 50
      t.st_point :coordinates, geographic: true, srid: 4326
      t.integer :display_order, null: false, default: 0

      t.timestamps
    end

    add_index :calendar_events, :coordinates, using: :gist
    add_index :calendar_events, :day_label
    add_index :calendar_events, :org_slug
    add_index :calendar_events, :topic_key

    create_table :event_rsvps do |t|
      t.references :calendar_event, null: false, foreign_key: true
      t.references :user, foreign_key: true
      t.string :attendee_name, null: false
      t.integer :party_size, null: false, default: 1
      t.string :checkin_code, null: false
      t.string :status, null: false, default: "confirmed"

      t.timestamps
    end

    add_index :event_rsvps, :checkin_code, unique: true
  end
end
