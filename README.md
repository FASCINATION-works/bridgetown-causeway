# Bridgetown::Causeway

## Installation

Install the gem and add to the application's Gemfile by executing:

```bash
bundle add bridgetown-causeway
```

If bundler is not being used to manage dependencies, install the gem by executing:

```bash
gem install bridgetown-causeway
```

## Usage

Bridgetown::Causeway adds a `bridgetown causeway` command. It publishes a draft post, then cross-posts it to social networks with [Causeway](https://github.com/FASCINATION-works/causeway).

### Configuration

Configure both gems in `config/initializers.rb`. Causeway holds the credentials and decides where to post and what the posts look like. See [its README](https://github.com/FASCINATION-works/causeway#usage) for every setting and how to get each network's tokens. Bridgetown::Causeway holds the settings for publishing a post.

```ruby
Bridgetown.configure do |config|
  require "causeway"
  require "bridgetown/causeway"

  Causeway.configure do |c|
    c.publishers = %i[mastodon bluesky]
    c.mastodon_token = ENV["MASTODON_TOKEN"]
    c.bluesky_handle = ENV["BLUESKY_HANDLE"]
    c.bluesky_app_password = ENV["BLUESKY_APP_PASSWORD"]
    c.extra_tags = ["blog"] # added to every post
  end

  Bridgetown::Causeway.configure do |c|
    c.default_description = "New on the blog."
    c.url_generator = ->(path, front_matter) do
      "https://example.com/#{File.basename(path, ".md")}/"
    end
  end
end
```

| Setting | Default | Description |
| --- | --- | --- |
| `url_generator` | none | A callable that takes the post's path and front matter and returns its public URL. Set it: without it, posts link to `https://example.com/missing-url`. |
| `default_description` | a placeholder | Used when the post has no `description` in its front matter. The default is a reminder to set it, so replace it. |
| `summarize_command` | none | A shell command that suggests a description, tags, and categories. See [Summaries](#summaries). |
| `after_publish` | none | A callable that takes the post's path and front matter. It runs after the post is renamed and marked published, before the commit. |
| `git_commit` | `true` | Commit and push the published post, and again after the social post IDs are saved. |
| `front_matter_keys` | `{ mastodon: "mastodon_toot_id", bluesky: "bluesky_post_uri" }` | The front matter field each network's post ID is saved in. Networks not listed use `<key>_post_id`, such as `linkedin_post_id`. |

Secrets can be callables, such as `` -> { `op read "op://..."`.strip } ``. Causeway calls them only when it posts, so builds and server boots never ask for them.

### Publishing a post

```bash
bin/bridgetown causeway src/_posts/my-post.md
```

For a post that isn't published yet, the command:

1. Runs `summarize_command`, if set, and asks you to choose and edit a description, tags, and categories.
2. Asks you to type `publish` to confirm.
3. Sets `date` to now, sets `published: true`, and renames the file to start with today's date.
4. Runs `after_publish`, then commits and pushes (when `git_commit` is on).
5. Waits for you to press Enter once the site is live.
6. Posts to each of Causeway's `publishers`, saves each post's ID in the front matter, then commits and pushes again.

The post text comes from Causeway's `template`. `{description}` is the post's `description`, or `default_description` if it has none. `{url}` comes from `url_generator`. `{tags}` comes from the post's `tags` plus Causeway's `extra_tags`. Use `--template` to post different text once, for example `--template "Updated: {url}"`. Causeway shortens the text to fit each network's length limit.

If a network fails, the command lists it and exits with an error. Fix the problem and run the command again. For a post that is already published, it skips straight to posting, and only posts to networks with no post ID in the front matter.

### Summaries

`summarize_command` is run three times, with `%{path}` replaced by the post's path. Each run should print JSON like this, optionally after a `Summarizing...` line:

```json
{ "result": { "summary": "A description.", "tags": ["ruby", "bridgetown"], "concepts": "ruby, static sites" } }
```

You choose one suggestion for each of `description`, `tags`, and `preview_text` (from `concepts`, capitalized), edit it, and it is saved to the front matter.

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake spec` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/FASCINATION-works/bridgetown-causeway. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/FASCINATION-works/bridgetown-causeway/blob/main/CODE_OF_CONDUCT.md).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the Bridgetown::Causeway project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/FASCINATION-works/bridgetown-causeway/blob/main/CODE_OF_CONDUCT.md).
