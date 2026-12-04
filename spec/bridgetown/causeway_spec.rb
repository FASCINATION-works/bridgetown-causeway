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

    it "has a placeholder default description" do
      expect(described_class.configuration.default_description).to include("Set default_description")
    end

    it "keeps the existing front matter keys for Mastodon and Bluesky" do
      expect(described_class.configuration.front_matter_key(:mastodon)).to eq("mastodon_toot_id")
      expect(described_class.configuration.front_matter_key(:bluesky)).to eq("bluesky_post_uri")
    end

    it "defaults other publishers' front matter keys to <key>_post_id" do
      expect(described_class.configuration.front_matter_key(:threads)).to eq("threads_post_id")
    end
  end
end
