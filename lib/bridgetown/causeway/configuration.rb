module Bridgetown
  module Causeway
    class Configuration
      attr_accessor :summarize_command, :url_generator, :after_publish, :git_commit

      # Used when a post has no description in its front matter.
      attr_accessor :default_description

      # The front matter field each publisher's post id is stored in, by
      # publisher key. Publishers not listed use "<key>_post_id". Which
      # publishers to post to is set with Causeway's `publishers`.
      attr_accessor :front_matter_keys

      def initialize
        @git_commit = true
        @default_description = "Set default_description in your Bridgetown::Causeway config."
        @front_matter_keys = { mastodon: "mastodon_toot_id", bluesky: "bluesky_post_uri" }
      end

      def front_matter_key(publisher_key)
        front_matter_keys.fetch(publisher_key, "#{publisher_key}_post_id")
      end
    end

    class << self
      def configuration
        @configuration ||= Configuration.new
      end

      def configure
        yield(configuration)
      end
    end
  end
end
