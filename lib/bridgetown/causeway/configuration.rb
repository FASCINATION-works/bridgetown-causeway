module Bridgetown
  module Causeway
    class Configuration
      attr_accessor :summarize_command
      attr_accessor :url_generator
      attr_accessor :after_publish
      attr_accessor :git_commit

      # [publisher, front_matter_key] pairs, posted to in order. Add
      # ::Causeway::Publishers::LinkedIn (key "linkedin_post_id") to opt in.
      attr_accessor :publishers

      def initialize
        @git_commit = true
        @publishers = [
          [::Causeway::Publishers::Mastodon.new, "mastodon_toot_id"],
          [::Causeway::Publishers::Bluesky.new, "bluesky_post_uri"]
        ]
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
