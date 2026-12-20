# SpinUnfurl

Link previews for a URL someone else chose. The same code runs on CRuby and compiles to a
native binary with [Spinel](https://github.com/matz/spinel).

```ruby
# Gemfile: gem "spin-unfurl"
require "spin_unfurl"

preview = SpinUnfurl.preview("https://github.com/matz/spinel", deadline: 5)
preview&.title       # plain text, up to 300 characters
preview&.description # plain text, up to 600 characters
preview&.url         # the page's og:url, or the URL asked for
preview&.image       # a JPEG, PNG, GIF or WebP URL, or nil
```

nil means there is nothing to show: no title and description in the OpenGraph (`og:`)
tags, not an HTML page, or a URL that may not be fetched. All values come from the page:
escape them when you show them.

## What it refuses

- Anything but `http` and `https` on their usual ports, and URLs with a user or password.
- Hosts with any private, loopback, link-local or reserved address, IPv4 or IPv6. Each
  name is looked up once and the connection goes to the checked address. Redirects (at
  most 5) are checked again.
- Pages over 5 MiB, headers over 32 KiB, and anything past `deadline:` seconds. The name
  lookup itself is left to the system's resolver, outside the deadline.

The `og:url` and image addresses it returns passed the same checks at fetch time. Whoever
opens them later resolves them again.

## Options

```ruby
# Read tweets through fxtwitter.com, a third-party service that serves OpenGraph tags.
SpinUnfurl.preview(url, rewrite: SpinUnfurl::TWITTER)

# Tests only: send a name to a local server, with no address check.
SpinUnfurl.preview(url, connect_to: {"page.test" => "127.0.0.1:4000"})
```

Never build `connect_to:` from anything a user sends.

## Parts

```ruby
link = SpinUnfurl::Link.parse("https://example.com/a") # nil unless it may be fetched
link.follow("b")                                       # where a redirect leads
SpinUnfurl::Address.public?("10.0.0.1")                # false
```

## Development

`./bin/verify` runs the test on CRuby and Spinel, with and without the signatures in
`sig/`, and checks the gem installs and loads both ways. `bin/lint` runs RuboCop and reek.
The test uses a local server and no network. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT, see [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
