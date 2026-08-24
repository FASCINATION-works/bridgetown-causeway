# frozen_string_literal: true

RSpec.describe Bridgetown::Causeway::Command do
  let(:command) { described_class.new }

  let(:content) do
    <<~POST
      ---
      layout: post
      title: "Understanding Rack"
      date: 2026-08-12 10:00:00 -0700
      categories: ruby
      tags: rack architecture
      published: false
      bluesky_post_uri:
      ---

      Back before 2007, the Ruby web ecosystem was a bit of a mess.
    POST
  end

  describe "argument parsing" do
    # Samovar parses in declaration order, so the flag has to follow the path
    it "reads the post path and the template flag" do
      command = described_class.new(["src/_posts/a-post.md", "-t", "New post: {url}"])

      expect(command.post_path).to eq("src/_posts/a-post.md")
      expect(command.options[:template]).to eq("New post: {url}")
    end

    it "leaves the template unset when the flag is absent" do
      command = described_class.new(["src/_posts/a-post.md"])

      expect(command.options[:template]).to be_nil
    end
  end

  describe "#parse_front_matter" do
    subject(:front_matter) { command.send(:parse_front_matter, content).first }

    it "keeps an unquoted date as a string so callbacks can Date.parse it" do
      expect(front_matter["date"]).to eq("2026-08-12 10:00:00 -0700")
      expect(Date.parse(front_matter["date"])).to eq(Date.new(2026, 8, 12))
    end

    it "strips surrounding quotes" do
      expect(front_matter["title"]).to eq("Understanding Rack")
    end

    it "keeps booleans as strings" do
      expect(front_matter["published"]).to eq("false")
    end

    it "reads an empty value as an empty string" do
      expect(front_matter["bluesky_post_uri"]).to eq("")
    end

    it "returns the body" do
      expect(command.send(:parse_front_matter, content).last)
        .to eq("\nBack before 2007, the Ruby web ecosystem was a bit of a mess.\n")
    end
  end

  describe "#update_front_matter_field" do
    it "flips published so the post reads as published" do
      updated = command.send(:update_front_matter_field, content, "published", "true")

      expect(command.send(:parse_front_matter, updated).first["published"]).to eq("true")
    end

    it "appends a field that isn't there yet" do
      updated = command.send(:update_front_matter_field, content, "mastodon_toot_id", "123")

      expect(command.send(:parse_front_matter, updated).first["mastodon_toot_id"]).to eq("123")
    end
  end
end
