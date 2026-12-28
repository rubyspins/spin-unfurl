# frozen_string_literal: true

# Read, not required: loading the library needs nokogiri.
version = File.read(File.join(__dir__, "lib", "spin_unfurl.rb"), encoding: "UTF-8")[/VERSION = "([^"]+)"/, 1]

Gem::Specification.new do |spec|
  spec.name = "spin-unfurl"
  spec.version = version
  spec.authors = ["SpinUnfurl contributors"]
  spec.summary = "SSRF-safe link previews for CRuby and Spinel"
  spec.description = "Reads a page's OpenGraph title, description and image for a URL someone else chose, " \
                     "refusing private addresses. Compiles natively with Spinel."
  spec.license = "MIT"
  spec.homepage = "https://github.com/rubyspins/spin-unfurl"
  spec.metadata = { "changelog_uri" => "https://github.com/rubyspins/spin-unfurl/blob/main/CHANGELOG.md",
                   "source_code_uri" => "https://github.com/rubyspins/spin-unfurl",
"rubygems_mfa_required" => "true" }
  spec.required_ruby_version = ">= 3.2"

  # Explicit file list works before the first git commit and ships both require spellings.
  spec.files = [
    "CHANGELOG.md",
    "LICENSE",
    "LICENSE-CAMPFIRE",
    "THIRD_PARTY_NOTICES.md",
    "README.md",
    "spin.toml",
    "spin-unfurl.rb",
    "spin_unfurl.rb",
    *Dir.glob("lib/**/*.rb", base: __dir__).sort,
    *Dir.glob("sig/**/*.rbs", base: __dir__).sort
  ].uniq
  spec.require_paths = ["lib"]
  spec.add_dependency "nokogiri", "~> 1.19"
  # rbs -I sig validate checks the signatures in sig/ (bin/verify runs it).
  spec.add_development_dependency "rbs", ">= 3.4", "< 5"
end
