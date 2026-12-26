# frozen_string_literal: true

module ::Jobs
  # Discourse AI skips posts by system, the usual author of imported articles, and
  # doesn't notice when only the translation changed on the blog.
  class GhostEmbedsLocalize < ::Jobs::Base
    def execute(args)
      return if !DiscourseGhostEmbeds.enabled? || !defined?(::DiscourseAi::Translation)

      post = Post.find_by(id: args[:post_id])
      topic = post&.topic
      embed = topic&.topic_embed
      page = TopicEmbed.find_remote(embed.embed_url) if embed
      return if page.nil?

      # Core only shows translations of content whose own language is known.
      [post, topic].each do |record|
        record.update_columns(locale: page.locale) if record.locale.blank? && page.locale
      end

      SiteSetting
        .content_localization_supported_locales
        .split("|")
        .each do |locale|
          next if LocaleNormalizer.is_same?(locale, post.locale)
          next if !DiscourseGhostEmbeds::PublishedTranslation.find(embed.embed_url, locale)

          ::DiscourseAi::Translation::PostLocalizer.localize(post, locale)
          ::DiscourseAi::Translation::TopicLocalizer.localize(topic, locale)
        end
    end
  end
end
