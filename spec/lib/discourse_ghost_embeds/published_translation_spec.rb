# frozen_string_literal: true

RSpec.describe DiscourseGhostEmbeds::PublishedTranslation do
  fab!(:post) { Fabricate(:post, user: Discourse.system_user) }

  let(:es_url) { "https://blog.example.com/dinero" }
  let(:en_url) { "https://en.blog.example.com/money/" }

  def page(lang:, title:, text:, es: "#{es_url}/")
    <<~HTML
      <!doctype html><html lang="#{lang}"><head><title>#{title}</title>
      <link rel="alternate" hreflang="es" href="#{es}">
      <link rel="alternate" hreflang="en" href="#{en_url}">
      </head><body><section class="gh-content">
        <p>#{text} And enough other words, one after the other, for this to be read as the article.</p>

            <p>An indented paragraph after a blank line, which Markdown would show as code.</p>
        <pre><code>one
two</code></pre>
      </section></body></html>
    HTML
  end

  def stub_page(url, html)
    stub_request(:any, url).to_return(
      status: 200,
      body: html,
      headers: {
        "Content-Type" => "text/html",
      },
    )
  end

  before do
    SiteSetting.jtech_enabled = true
    SiteSetting.ghost_embeds_enabled = true
    SiteSetting.allowed_embed_selectors = ".gh-content"
    SiteSetting.content_localization_enabled = true
    SiteSetting.content_localization_supported_locales = "es|en"
    post.update!(cook_method: Post.cook_methods[:raw_html])
    Fabricate(:topic_embed, post: post, topic: post.topic, embed_url: es_url)
    stub_page(es_url, page(lang: "es", title: "Para qué usamos dinero", text: "Texto propio."))
    stub_page(en_url, page(lang: "en", title: "What we use money for", text: "Our own text."))
  end

  it "uses the blog's version as the translation of the post and its title" do
    Jobs::GhostEmbedsLocalize.new.execute(post_id: post.id)

    localization = post.reload.localizations.find_by(locale: "en")
    expect(post.locale).to eq("es")
    expect(localization.post_version).to eq(post.version)
    expect(localization.cooked).to include("Our own text.", %(href="#{en_url}"))
    expect(post.topic.localizations.find_by(locale: "en").title).to eq("What we use money for")
  end

  it "keeps paragraphs and code as they are on the blog" do
    Jobs::GhostEmbedsLocalize.new.execute(post_id: post.id)

    cooked = Nokogiri::HTML5.fragment(post.localizations.find_by(locale: "en").cooked)
    expect(cooked.css("pre").map(&:text)).to eq(["one\ntwo"])
    expect(cooked.css("p").map(&:text)).to include(a_string_starting_with("An indented paragraph"))
  end

  it "ignores a translation that belongs to another article" do
    other = "https://blog.example.com/otro/"
    stub_page(en_url, page(lang: "en", title: "Another", text: "Not this one.", es: other))

    expect(described_class.find(es_url, "en")).to be_nil
  end

  it "returns nothing for a language the blog doesn't publish" do
    expect(described_class.find(es_url, "fr")).to be_nil
  end

  it "keeps the saved translation when the blog can't be reached" do
    Jobs::GhostEmbedsLocalize.new.execute(post_id: post.id)
    stub_request(:any, en_url).to_return(status: 503)

    expect { DiscourseAi::Translation::PostLocalizer.localize(post, "en") }.to raise_error(
      described_class::Unavailable,
    )
    expect(post.localizations.find_by(locale: "en").cooked).to include("Our own text.")
  end

  it "leaves the translation to Discourse AI when there is none saved" do
    stub_request(:any, en_url).to_return(status: 503)

    expect(described_class.for(post, post.topic.topic_embed, "en")).to be_nil
  end

  it "localizes after importing" do
    expect_enqueued_with(job: :ghost_embeds_localize, args: { post_id: post.id }) do
      TopicEmbed.import_remote(es_url, user: post.user)
    end
  end

  it "does nothing when the module is off" do
    SiteSetting.ghost_embeds_enabled = false

    Jobs::GhostEmbedsLocalize.new.execute(post_id: post.id)
    expect(post.localizations).to be_empty
  end
end
