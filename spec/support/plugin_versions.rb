# frozen_string_literal: true

# Core's admin plugins page runs git for every plugin the first time it's asked,
# then remembers the answers. From this large a process that takes 5 seconds, and
# over 10 on a busy machine: longer than a system spec waits for a page. So ask
# before the first one starts.
RSpec.configure do |config|
  config.before(:each, type: :system) { Discourse.plugins.each(&:commit_url) }
end
