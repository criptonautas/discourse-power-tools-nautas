# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Power Tools Nautas summary email" do
  fab!(:user) { Fabricate(:user, last_seen_at: 1.month.ago) }
  fab!(:topic) { Fabricate(:topic, created_at: 1.day.ago, title: "Reading a retest step by step") }
  fab!(:first_post) do
    Fabricate(:post, topic: topic, raw: "The opening post explains it <b>at length</b> & more")
  end

  let(:mail) { UserNotifications.digest(user) }
  let(:html) { mail.html_part.body.to_s }
  let(:text) { mail.text_part.body.to_s }

  before { SiteSetting.nautas_digest_enabled = true }

  it "is core's email while the setting is off" do
    SiteSetting.nautas_digest_enabled = false
    expect(html).to include("digest-content-header")
    expect(html).not_to include("nautas-digest-topic")
  end

  it "lists only topics, with the start of the first post when there's no summary" do
    expect(html).to include("nautas-digest-topic", topic.title, topic.relative_url)
    expect(html).to include("The opening post explains it", "&amp; more")
    expect(html).not_to include("digest-content-header", "digest-topic-stats", "digest-button")
    expect(html).to include("/email/unsubscribe/")
    expect(text).to include(topic.title, "The opening post explains it", "/email/unsubscribe/")
  end

  it "keeps the most relevant topics, up to digest_topics" do
    SiteSetting.digest_topics = 1
    other = Fabricate(:topic, created_at: 1.day.ago, title: "A second topic nobody looked at")
    Fabricate(:post, topic: other)
    TopTopic.refresh!
    expect(html.scan("nautas-digest-topic").size).to eq(1)
  end

  it "doesn't show a hidden first post" do
    first_post.update!(hidden: true)
    expect(html).to include(topic.title)
    expect(html).not_to include("The opening post explains it")
  end

  context "with Discourse AI summaries", if: defined?(::DiscourseAi::Summarization) do
    before do
      SiteSetting.discourse_ai_enabled = true
      AiSummary.create!(
        target: topic,
        summary_type: :gist,
        summarized_text: "How to tell a retest from a <trap>",
        algorithm: "test",
        original_content_sha: "test",
        locale: SiteSetting.default_locale,
        origin: :system,
      )
    end

    it "shows the stored summary, escaped, instead of the post" do
      Guardian.any_instance.stubs(:can_see_gists?).returns(true)
      expect(html).to include("How to tell a retest from a &lt;trap&gt;")
      expect(html).not_to include("The opening post explains it")
      expect(text).to include("How to tell a retest from a <trap>")
    end

    it "doesn't show it to readers who can't see summaries on the forum" do
      Guardian.any_instance.stubs(:can_see_gists?).returns(false)
      expect(html).not_to include("How to tell a retest")
      expect(html).to include("The opening post explains it")
    end
  end
end
