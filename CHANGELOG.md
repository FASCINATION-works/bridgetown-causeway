## [Unreleased]

## [0.1.0] - 2026-12-03

- Requires causeway 0.2.0. Composing, truncating, and posting now happen in
  causeway (`Causeway.compose` and `Causeway.post`), so every publisher's post is
  truncated to fit, including posts made with `--template`.
- Breaking: which publishers to post to is set with causeway's `publishers`
  setting. `front_matter_keys` maps each publisher key to the front matter field
  its post id is stored in; Mastodon and Bluesky keep `mastodon_toot_id` and
  `bluesky_post_uri`, and others default to `<key>_post_id`.
- Breaking: posts without a description now use `default_description`, a
  placeholder to replace in your config, instead of a built-in description.
- Breaking: `#blog` is no longer added to every post. Set causeway's
  `extra_tags = ["blog"]` to keep it.

## [0.0.1] - 2026-08-24

- Initial release
