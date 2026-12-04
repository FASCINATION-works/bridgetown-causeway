# frozen_string_literal: true

require "bridgetown"
require "bridgetown-core/commands/concerns/configuration_overridable"
require "json"
require "reline"
require "shellwords"

module Bridgetown
  module Causeway
    class Command < Bridgetown::Command
      include Bridgetown::Commands::ConfigurationOverridable

      self.description = "Publish a Bridgetown post and cross-post it via Causeway"

      one :post_path, "Path to the post to publish", required: true

      options do
        Bridgetown::Commands::ConfigurationOverridable.include_options(self)
        option "-t/--template <TEXT>",
               "Social post template ({url} is replaced with the post URL)"
      end

      def call # rubocop:disable Metrics
        path = post_path

        abort "No post found at #{path}" unless File.exist?(path)

        config = configuration_with_overrides(options, Bridgetown::Current.preloaded_configuration)
        config.run_initializers! context: :static

        content = File.read(path)
        front_matter, _body = parse_front_matter(content)

        already_published = front_matter["published"] == "true"

        unless already_published
          # Ask for summaries if summarize_command is present
          cmd = Bridgetown::Causeway.configuration.summarize_command
          if cmd
            summaries = []
            3.times do |i|
              puts "Running summary #{i + 1}/3..."
              eval_cmd = cmd.gsub("%{path}", path.shellescape)
              output = `#{eval_cmd} 2>/dev/null`
              begin
                summaries << JSON.parse(output.split("Summarizing...").last)["result"]
              rescue StandardError => e
                puts "Failed to parse summary output: #{e.message}"
              end
            end

            # Prompt to choose
            if summaries.any?
              desc_values = summaries.map { |s| s["summary"] }
              tag_values = summaries.map { |s| s["tags"]&.join(" ") }
              concept_values = summaries.map { |s| s["concepts"] }

              edited_summary = pick_field("Description", desc_values)
              edited_tags = pick_field("Tags", tag_values)
              edited_categories = pick_field("Categories", concept_values)

              if edited_summary
                safe_summary = edited_summary.strip.gsub('"', '\\"')
                content = update_front_matter_field(content, "description", %("#{safe_summary}"))
              end
              content = update_front_matter_field(content, "tags", edited_tags.strip) if edited_tags
              if edited_categories
                capitalized_cats = edited_categories.split(",").map(&:strip).map(&:capitalize).join(", ")
                content = update_front_matter_field(content, "preview_text", capitalized_cats)
              end

              File.write(path, content)
              front_matter, _body = parse_front_matter(content)
            end
          end

          print "\nType 'publish' to confirm publishing: "
          confirmation = $stdin.gets.strip
          abort "Publishing aborted." unless confirmation.downcase == "publish"
        end

        if already_published
          url = generate_url(path, front_matter)
          # check pending
          pending = ::Causeway.publishers.reject { |publisher| posted?(front_matter, publisher.key) }

          abort "Post is already fully published to all networks: #{path}" if pending.empty?
          puts "Post already published. Resuming social posts for: #{pending.map(&:name).join(", ")}"
        else
          # Rename and update date
          old_path = path
          now = Time.now
          new_date_str = now.strftime("%Y-%m-%d %H:%M:%S %z")
          new_prefix = now.strftime("%Y-%m-%d")

          content = if content =~ /^date:.*$/
                      content.sub(/^date:.*$/, "date: #{new_date_str}")
                    else
                      update_front_matter_field(content, "date", new_date_str)
                    end

          content = update_front_matter_field(content, "published", "true")

          basename = File.basename(path)
          new_basename = if basename.match?(/^\d{4}-\d{2}-\d{2}-/)
                           basename.sub(/^\d{4}-\d{2}-\d{2}-/, "#{new_prefix}-")
                         else
                           "#{new_prefix}-#{basename}"
                         end

          new_path = File.join(File.dirname(path), new_basename)

          if old_path != new_path
            File.write(old_path, content)
            File.rename(old_path, new_path)
            path = new_path
            git("rm", "--cached", old_path, allow_failure: true) if Bridgetown::Causeway.configuration.git_commit
            git("add", path) if Bridgetown::Causeway.configuration.git_commit
          else
            File.write(path, content)
            git("add", path) if Bridgetown::Causeway.configuration.git_commit
          end

          # Re-parse front matter
          front_matter, _body = parse_front_matter(content)
          url = generate_url(path, front_matter)

          if Bridgetown::Causeway.configuration.after_publish
            Bridgetown::Causeway.configuration.after_publish.call(path, front_matter)
          end

          if Bridgetown::Causeway.configuration.git_commit
            git("commit", "-m", "Publish #{File.basename(path)}")
            git("push")
            puts "Committed and pushed."
          end

          puts "\nWaiting for deployment..."
          print "Press Enter when the site is live: "
          $stdin.gets
        end

        # Post to networks
        text = ::Causeway.compose(
          description: front_matter["description"] || Bridgetown::Causeway.configuration.default_description,
          url: url,
          tags: front_matter["tags"] || "",
          template: options[:template] || ::Causeway.configuration.template
        )

        puts "Base social post text (#{text.length} chars):\n---\n#{text}\n---"

        posted_keys = ::Causeway.publishers.map(&:key).select { |key| posted?(front_matter, key) }
        posted_keys.each { |key| puts "#{key}: already posted (#{front_matter[front_matter_key(key)]}), skipping." }

        posted = []
        errors = []

        ::Causeway.post(text, skip: posted_keys) do |publisher, result|
          if result[:error]
            puts "#{publisher.name}: FAILED\n  #{result[:error]}"
            errors << publisher.name
          else
            puts "#{publisher.name}: OK\n  #{result[:url]}"
            File.write(path, update_front_matter_field(File.read(path), front_matter_key(publisher.key), result[:id]))
            posted << publisher.name
          end
        end

        if posted.any? && Bridgetown::Causeway.configuration.git_commit
          git("add", path)
          git("commit", "-m", "Add social post IDs to #{File.basename(path)}")
          git("push")
          puts "\nCommitted and pushed social post IDs (#{posted.join(", ")})."
        end

        if errors.any?
          puts "\nFailed to post to: #{errors.join(", ")}"
          puts "Fix the issue and re-run to resume."
          exit 1
        end

        puts "\nDone!"
      end

      private

      def front_matter_key(publisher_key)
        Bridgetown::Causeway.configuration.front_matter_key(publisher_key)
      end

      def posted?(front_matter, publisher_key)
        !front_matter[front_matter_key(publisher_key)].to_s.empty?
      end

      # Values are deliberately kept as strings: YAML would coerce `date:` into a
      # Time, which breaks url_generator callbacks that expect to `Date.parse` it.
      def parse_front_matter(content)
        match = content.match(/\A---\n(.*?\n)---\n(.*)\z/m)
        abort "Invalid front matter" unless match

        front_matter = {}
        match[1].each_line do |line|
          next unless line =~ /\A(\w[\w_]*):\s*(.*)\s*\z/

          key = Regexp.last_match(1)
          value = Regexp.last_match(2).strip
          value = value[1..-2] if value.start_with?('"') && value.end_with?('"')
          front_matter[key] = value
        end

        [front_matter, match[2]]
      end

      def update_front_matter_field(content, field, value)
        if content =~ /\A(---\s*\n.*?\n?)^((---|\.\.\.)\s*$\n?)/m
          front_matter = ::Regexp.last_match(1)
          body = ::Regexp.last_match.post_match || ""

          front_matter = if front_matter.match?(/^#{field}:/)
                           front_matter.sub(/^#{field}:.*$/, "#{field}: #{value}")
                         else
                           front_matter + "#{field}: #{value}\n"
                         end

          "#{front_matter}---\n#{body}"
        else
          "---\n#{field}: #{value}\n---\n#{content}"
        end
      end

      def generate_url(path, front_matter)
        if Bridgetown::Causeway.configuration.url_generator
          Bridgetown::Causeway.configuration.url_generator.call(path, front_matter)
        else
          "https://example.com/missing-url"
        end
      end

      def git(*args, allow_failure: false)
        success = system("git", *args)
        abort "Git command failed: git #{args.join(" ")}" if !success && !allow_failure
      end

      def pick_field(label, values)
        deduped = values.compact.uniq
        puts "\n#{label}:"
        deduped.each_with_index do |v, i|
          puts "  [#{i + 1}] #{v}"
        end
        print "Choose (1-#{deduped.size}, or 0 to skip): "
        num = $stdin.gets.strip.to_i
        return nil if num == 0

        chosen = num > 0 && num <= deduped.size ? deduped[num - 1] : deduped[0]
        ask_with_default("Edit: ", chosen)
      end

      def ask_with_default(prompt, default)
        Reline.pre_input_hook = lambda {
          Reline.insert_text(default || "")
          Reline.redisplay
          Reline.pre_input_hook = nil
        }
        Reline.readline(prompt, false)
      end
    end
  end
end
