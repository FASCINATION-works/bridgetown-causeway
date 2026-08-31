# frozen_string_literal: true

RSpec.describe Bridgetown::Causeway do
  it "has a version number" do
    expect(Bridgetown::Causeway::VERSION).not_to be nil
  end

  describe ".configure" do
    it "yields the configuration" do
      described_class.configure { |c| c.summarize_command = "bin/summarize FILE" }

      expect(described_class.configuration.summarize_command).to eq("bin/summarize FILE")
    end

    it "commits to git by default" do
      expect(described_class.configuration.git_commit).to be true
    end

    it "posts to Mastodon and Bluesky by default" do
      expect(described_class.configuration.publishers.map { |pub, key| [pub.class, key] }).to eq(
        [
          [::Causeway::Publishers::Mastodon, "mastodon_toot_id"],
          [::Causeway::Publishers::Bluesky, "bluesky_post_uri"]
        ]
      )
    end
  end
end
