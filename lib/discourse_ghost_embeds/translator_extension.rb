# frozen_string_literal: true

module DiscourseGhostEmbeds
  # Discourse AI translates again whenever a post is edited or backfilled. Answering
  # from here, instead of saving over its result, keeps the blog's own text in place.
  module PostRawTranslatorExtension
    def translate
      embed = @post.topic&.topic_embed if DiscourseGhostEmbeds.enabled? && @post&.is_first_post?
      article = PublishedTranslation.for(@post, embed, @target_locale) if embed &&
        @text == @post.raw
      article&.raw || super
    end
  end

  module TopicTitleTranslatorExtension
    def translate
      embed = @topic&.topic_embed if DiscourseGhostEmbeds.enabled?
      article = PublishedTranslation.for(@topic, embed, @target_locale) if embed &&
        @text == @topic.title
      article&.title.presence || super
    end
  end
end
