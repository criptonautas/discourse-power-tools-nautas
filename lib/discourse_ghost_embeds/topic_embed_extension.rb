# frozen_string_literal: true

module DiscourseGhostEmbeds
  module FetchResponseExtension
    attr_accessor :locale, :alternates
  end

  module TopicEmbedExtension
    # **options, because core's signature varies between versions.
    def parse_html(html, url, **options)
      return super unless DiscourseGhostEmbeds.enabled?

      response = super(Cleaner.before_import(html, url), url, **options)
      response.body = Cleaner.after_import(response.body)
      page = Nokogiri.HTML5(html)
      response.locale = page.at_css("html")&.[]("lang").presence
      response.alternates =
        page
          .css("link[rel=alternate][hreflang][href]")
          .to_h { |link| [link["hreflang"], link["href"]] }
      response
    end

    def import_remote(url, opts = nil)
      post = super
      if post && DiscourseGhostEmbeds.enabled?
        ::Jobs.enqueue(:ghost_embeds_localize, post_id: post.id)
      end
      post
    end
  end
end
