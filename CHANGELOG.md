# Changelog

## Unreleased

- Needs Ruby 3.4 or later. Ruby 3.2 has reached the end of its life, and 3.3 does in March 2027.

## 0.1.3 (2026-12-31)

- The gem's files have no `# frozen_string_literal: true`: run Ruby with `--enable-frozen-string-literal` to freeze string literals, as Spinel does.

## 0.1.2 (2026-12-28)

- The code is formatted with [spin-lint](https://github.com/rubyspins/spin-lint). The gem's behavior does not change.

## 0.1.1 (2026-12-25)

- Checked with [Spinel 2026.12.22.1](https://github.com/matz/spinel/releases/tag/2026.12.22.1), the official
  release, instead of our fork. The gem's behavior does not change.

## 0.1.0 (2026-12-21)

First version, extracted from the link previews of the Ruby Spins Campfire port.

- `SpinUnfurl.preview`: a page's OpenGraph title, description, URL and image, with public
  addresses only, a deadline and size limits.
- `SpinUnfurl::Link.parse` and `SpinUnfurl::Address.public?`.
- RBS signatures in `sig/spin_unfurl.rbs`, shipped in the gem.
