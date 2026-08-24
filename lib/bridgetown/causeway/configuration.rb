module Bridgetown
  module Causeway
    class Configuration
      attr_accessor :summarize_command
      attr_accessor :url_generator
      attr_accessor :after_publish
      attr_accessor :git_commit

      def initialize
        @git_commit = true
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
