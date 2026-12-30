# frozen_string_literal: true

require "rails_helper"
require_relative "../../db/migrate/20261230000001_choose_event_signup_by_topic"

RSpec.describe ChooseEventSignupByTopic do
  fab!(:event_post, :post)

  def stored(name)
    DB.query_single("SELECT value FROM site_settings WHERE name = ?", name).first
  end

  def store_post_ids(value)
    DB.exec(<<~SQL, value:)
      INSERT INTO site_settings (name, data_type, value, created_at, updated_at)
      VALUES ('nautas_event_signup_post_ids', 8, :value, NOW(), NOW())
    SQL
  end

  it "keeps the first listed event that exists, as its topic" do
    store_post_ids("0|#{event_post.id}|#{Fabricate(:post).id}")

    described_class.new.up

    expect(stored("nautas_event_signup_topic")).to eq(event_post.topic_id.to_s)
    expect(stored("nautas_event_signup_post_ids")).to be_nil
  end

  it "leaves the setting off when no event was listed" do
    store_post_ids("")

    described_class.new.up

    expect(stored("nautas_event_signup_topic")).to be_nil
  end
end
