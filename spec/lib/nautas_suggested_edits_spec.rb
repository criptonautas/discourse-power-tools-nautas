# frozen_string_literal: true

require "rails_helper"

# nautas_rebase_suggested_edits, run against core's bundled suggested-edits.
RSpec.describe NautasSuggestedEdits do
  fab!(:admin)
  fab!(:topic)
  fab!(:post) { Fabricate(:post, topic: topic, raw: "Line one\nLine two\nLine three\nLine four") }

  before do
    SiteSetting.jtech_enabled = true
    SiteSetting.suggested_edits_enabled = true
    SiteSetting.nautas_rebase_suggested_edits = true
  end

  def suggest(raw)
    SuggestedEdit.create!(
      post: post,
      user: Fabricate(:user),
      raw_suggestion: raw,
      base_post_version: post.version,
    ).tap(&:replace_changes!)
  end

  def apply(suggestion, **params)
    result =
      SuggestedEdits::ApplySuggestion.call(
        params: {
          suggestion_id: suggestion.id,
          accepted_change_ids: suggestion.edit_changes.pluck(:id),
          **params,
        },
        guardian: admin.guardian,
      )
    expect(result).to run_successfully
    post.reload
  end

  let!(:applied) { suggest("Line one\nLine two, now longer\nLine three\nLine four") }

  it "keeps suggestions that change other lines, before and after the applied one" do
    before = suggest("Line 1\nLine two\nLine three\nLine four")
    after = suggest("Line one\nLine two\nLine three\nLine 4")

    apply(applied)
    expect([before, after].map { |suggestion| suggestion.reload.status }).to eq(%w[pending pending])
    expect(after.based_on?(post)).to eq(true)

    apply(after)
    apply(before.reload)
    expect(post.raw).to eq("Line 1\nLine two, now longer\nLine three\nLine 4")
  end

  it "marks suggestions that change the same lines stale" do
    other = suggest("Line one\nLine 2\nLine three\nLine four")

    apply(applied)

    expect(other.reload).to be_stale
  end

  it "marks two insertions at the same point stale" do
    first = suggest("Line one\nLine two\nFirst\nLine three\nLine four")
    second = suggest("Line one\nLine two\nSecond\nLine three\nLine four")

    apply(first)

    expect(second.reload).to be_stale
  end

  it "leaves already outdated suggestions stale" do
    other = suggest("Line one\nLine two\nLine three\nLine 4")
    other.update_columns(base_post_version: post.version - 1)

    apply(applied)

    expect(other.reload).to be_stale
  end

  it "accounts for a reworded change" do
    other = suggest("Line one\nLine two\nLine three\nLine 4")

    apply(applied, change_overrides: { applied.edit_changes.first.id.to_s => "Reworded\n" })

    expect(other.reload).to be_pending
    expect(other.raw_suggestion).to eq("Line one\nReworded\nLine three\nLine 4")
  end

  it "keeps the uploads of a suggestion that stays pending" do
    upload = Fabricate(:upload)
    other = suggest("Line one\nLine two\nLine three\n![lake](#{upload.short_url})")

    apply(applied)

    expect(other.upload_references.pluck(:upload_id)).to eq([upload.id])
  end

  it "tells only the authors of resolved suggestions" do
    kept = suggest("Line one\nLine two\nLine three\nLine 4")
    conflicting = suggest("Line one\nLine 2\nLine three\nLine four")

    messages = MessageBus.track_publish("/suggested-edits/topic/#{topic.id}") { apply(applied) }

    ids =
      messages.filter_map do |message|
        message.data[:suggestion_id] if message.data[:type] == "suggested_edit_resolved"
      end
    expect(ids).to contain_exactly(applied.id, conflicting.id)
    expect(kept.reload).to be_pending
  end

  it "rejects a revision written before the suggestion was moved" do
    other = suggest("Line one\nLine two\nLine three\nLine 4")
    old_raw = post.raw
    group = Fabricate(:group, users: [other.user])
    SiteSetting.suggested_edits_suggest_groups = "1|2|#{group.id}"
    SiteSetting.suggested_edits_included_categories = topic.category_id.to_s

    apply(applied)
    result =
      SuggestedEdits::ReviseSuggestion.call(
        params: {
          suggestion_id: other.id,
          raw: "Line one\nLine two\nLine three\nLine IV",
          original_text: old_raw,
        },
        guardian: User.find(other.user_id).guardian,
      )

    expect(result).to fail_a_step(:ensure_post_unchanged)
  end

  it "does what core does while it or the master switch is off" do
    SiteSetting.nautas_rebase_suggested_edits = false
    other = suggest("Line one\nLine two\nLine three\nLine 4")

    apply(applied)

    expect(other.reload).to be_stale
  end
end
