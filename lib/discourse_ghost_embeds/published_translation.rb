# frozen_string_literal: true

module DiscourseGhostEmbeds
  # The article as the blog itself publishes it in another language, found through
  # the page's hreflang links.
  module PublishedTranslation
    Article = Struct.new(:title, :raw, keyword_init: true)
    Unavailable = Class.new(StandardError)

    def self.find(embed_url, locale)
      page = fetch(embed_url)
      url = page.alternates.find { |lang, _| LocaleNormalizer.is_same?(lang, locale) }&.last
      return if url.nil?

      translation = fetch(url)
      return if translation.body.blank?
      # Two articles can name the same translation; only the one it names back is right.
      return if translation.alternates.values.none? { |back| same_page?(back, embed_url) }

      Article.new(title: translation.title, raw: raw_for(translation.body, url, locale))
    end

    # With the blog out of reach, a translation already saved is kept; without one,
    # the caller falls back to a machine translation.
    def self.for(record, embed, locale)
      find(embed.embed_url, locale)
    rescue Unavailable
      raise if record.localizations.exists?(locale: locale.to_s.sub("-", "_"))
    end

    def self.fetch(url)
      TopicEmbed.find_remote(url) || raise(Unavailable, url)
    end

    def self.same_page?(one, other)
      TopicEmbed.normalize_url(one) == TopicEmbed.normalize_url(other)
    end

    def self.raw_for(body, url, locale)
      link = ERB::Util.html_escape(UrlHelper.normalized_encode(url))
      source =
        I18n.with_locale(locale) do
          I18n.t("embed.imported_from", link: "<a href='#{link}'>#{link}</a>")
        end
      html = TopicEmbed.absolutize_urls(url, body)
      single_line("<div>#{html}<hr><small>#{source}</small></div>")
    end

    # Core cooks translations as Markdown even when the post is raw HTML, and there a
    # blank or indented line turns the rest of the article into a code block.
    def self.single_line(html)
      fragment = Nokogiri::HTML5.fragment(html)
      fragment
        .xpath(".//text()[not(ancestor::pre)]")
        .each { |text| text.content = text.content.gsub(/[ \t\r\n]+/, " ") }
      fragment.to_html.gsub("\n", "&#10;")
    end
    private_class_method :fetch, :same_page?, :raw_for, :single_line
  end
end
