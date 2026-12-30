# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Event sign-up links" do
  fab!(:admin)
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }

  let(:event_post) do
    PostCreator.create!(
      admin,
      title: "Live session about the community",
      raw:
        "Join us.\n\n[event start=\"#{1.week.from_now.strftime("%Y-%m-%d %H:%M")}\" status=\"public\"]\n[/event]",
    )
  end
  let(:event) { DiscourseEvents::Events::Event.find(event_post.id) }

  before do
    SiteSetting.jtech_enabled = true
    SiteSetting.discourse_events_enabled = true
    SiteSetting.discourse_post_event_enabled = true
    SiteSetting.discourse_post_event_allowed_on_groups = Group::AUTO_GROUPS[:staff]
    SiteSetting.nautas_event_signup_topic = event_post.topic_id
  end

  it "marks the visitor as going and opens the event" do
    sign_in(user)
    visit("/?vivo=#{event_post.topic_id}")

    expect(page).to have_current_path(%r{/t/.*/#{event_post.topic_id}}, wait: 10)
    expect(event.invitees.find_by(user: user).status).to eq(
      DiscourseEvents::Events::Invitee.statuses[:going],
    )
  end

  it "ignores topics other than the chosen one" do
    SiteSetting.nautas_event_signup_topic = Fabricate(:topic).id
    sign_in(user)
    visit("/?vivo=#{event_post.topic_id}")

    expect(page).to have_css(".topic-list", wait: 10)
    expect(event.invitees.where(user: user)).to be_empty
  end

  it "does nothing for anonymous visitors" do
    visit("/?vivo=#{event_post.topic_id}")

    expect(page).to have_css(".topic-list", wait: 10)
    expect(event.invitees).to be_empty
  end
end
