# frozen_string_literal: true

# The summary email as one list: the top topics, each with the one-line AI
# summary Discourse AI already stored for it. Nothing is generated on sending.
module ::NautasDigest
  TEMPLATE = "user_notifications/nautas_digest"

  def self.enabled?
    SiteSetting.jtech_enabled && SiteSetting.nautas_digest_enabled
  end

  def self.content(content, user)
    topics = content[:topics].first(SiteSetting.digest_topics)
    content.merge(
      topics: topics,
      posts: [],
      template: TEMPLATE,
      template_locals: {
        gists: gists(topics, user),
      },
    )
  end

  # Topic id => summary, for readers who may see AI summaries on the forum.
  def self.gists(topics, user)
    return {} unless defined?(::DiscourseAi::Summarization) && SiteSetting.discourse_ai_enabled
    guardian = user.guardian
    return {} unless guardian.can_see_gists?

    ActiveRecord::Associations::Preloader.new(
      records: topics,
      associations: :ai_gist_summaries,
    ).call
    topics
      .to_h do |topic|
        [
          topic.id,
          ::DiscourseAi::Summarization.gist_for(topic, scope: guardian)&.summarized_text.presence,
        ]
      end
      .compact
  end

  module Helper
    # For topics with no summary yet: the start of the first post, as plain text.
    def nautas_digest_excerpt(topic)
      post = topic.first_post
      return "" if post.nil? || post.hidden? || post.user_deleted
      PrettyText.excerpt(
        digest_post_cooked(post),
        200,
        strip_links: true,
        strip_images: true,
        text_entities: true,
      )
    end
  end
end
