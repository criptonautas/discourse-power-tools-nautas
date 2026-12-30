# frozen_string_literal: true

# Core's suggested-edits marks every other pending suggestion on a post stale
# when one is applied. With nautas_rebase_suggested_edits on, those that change
# other lines move onto the new version and stay pending.
module ::NautasSuggestedEdits
  PostBefore = Struct.new(:version, :raw)
  Shifted = Struct.new(:position, :start_offset, :before_text, :after_text)

  def self.enabled?
    SiteSetting.jtech_enabled && SiteSetting.nautas_rebase_suggested_edits
  end

  # The changes moved past the applied ones, or nil when any of them touch.
  def self.shift(changes, applied)
    return if changes.any? { |change| applied.any? { |other| overlap?(other, change) } }

    changes.map do |change|
      before = applied.select { |other| finish(other) <= change.start_offset }
      growth = before.sum { |other| other.after_text.length - other.before_text.length }
      Shifted.new(
        change.position,
        change.start_offset + growth,
        change.before_text,
        change.after_text,
      )
    end
  end

  def self.finish(change)
    change.start_offset + change.before_text.length
  end

  # Adjacent changes don't overlap; two insertions at the same point do, since
  # their order is ambiguous.
  def self.overlap?(one, two)
    return one.start_offset == two.start_offset if one.before_text.empty? && two.before_text.empty?

    one.start_offset < finish(two) && two.start_offset < finish(one)
  end

  # Prepended onto SuggestedEdits::Action::ApplyChanges.
  module ApplyChangesExtension
    def call
      if ::NautasSuggestedEdits.enabled?
        @post_before = PostBefore.new(post.version, post.raw)
        @expected_raw = suggested_edit.raw_with(changes)
      end
      super
    end

    private

    # Runs inside the edit's transaction, with the post locked. What core just
    # marked stale and can move goes back to pending.
    def resolve_suggestions
      resolved = super
      # Offsets only account for the accepted changes, not for other cleanup on save.
      return resolved if @post_before.nil? || post.raw != @expected_raw.rstrip

      others = SuggestedEdit.where(id: resolved.keys - [suggested_edit.id]).includes(:edit_changes)
      resolved.except(*others.select { |other| rebase(other) }.map(&:id))
    end

    def rebase(other)
      return false if !other.based_on?(@post_before)

      shifted = ::NautasSuggestedEdits.shift(other.edit_changes.to_a, changes)
      return false if shifted.nil?

      raw = SuggestedEdits::ChangeApplier.call(raw: post.raw, changes: shifted)
      return false if raw.blank?

      other
        .edit_changes
        .zip(shifted) { |change, moved| change.update_columns(start_offset: moved.start_offset) }
      other.update!(status: :pending, base_post_version: post.version, raw_suggestion: raw)
    rescue SuggestedEdits::ChangeApplier::MismatchError
      false
    end
  end
end
