# frozen_string_literal: true

require_relative "spin_unfurl/address"
require_relative "spin_unfurl/fetcher"
require_relative "spin_unfurl/link"

# Link previews that are safe to fetch for a URL someone else chose.
module SpinUnfurl
  VERSION = "0.1.0"

  # A page's title and description, its address, and its image's address or nil.
  Preview = Struct.new(:title, :description, :url, :image)

  # A rewrite that reads tweets through fxtwitter.com, which serves OpenGraph tags.
  TWITTER = {
    "twitter.com" => "fxtwitter.com", "www.twitter.com" => "fxtwitter.com",
    "x.com" => "fxtwitter.com", "www.x.com" => "fxtwitter.com"
  }.freeze

  @init_count = (@init_count || 0) + 1

  def self.init_count
    @init_count
  end

  # The Preview of url, or nil when there is nothing safe to show.
  #
  # deadline:: seconds for the whole preview, the image check included.
  # rewrite:: {host => other host} to fetch a page from somewhere else, such as TWITTER.
  # connect_to:: {host => "ip:port"} for tests. It skips the address check for those hosts.
  def self.preview(url, deadline: 5, rewrite: {}, connect_to: {})
    Fetcher.new(deadline, rewrite, connect_to).preview(url)
  end
end
