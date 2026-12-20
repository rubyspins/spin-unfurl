# frozen_string_literal: true

require_relative "client"
require_relative "deadline"
require_relative "link"
require_relative "page"
require_relative "resolver"

module SpinUnfurl
  # One preview: the page, its tags, and the checks on what they link to.
  class Fetcher
    MAX_TITLE = 300
    MAX_DESCRIPTION = 600
    IMAGE_TYPES = %w[image/jpeg image/png image/gif image/webp].freeze
    # Paths that name a download or a media file, which has no tags to read.
    FILES = /\.(?:zip|tar|gz|bz2|xz|rar|7z|dmg|exe|msi|pkg|deb|iso|jpe?g|png|gif|bmp|
                  mp4|mov|avi|mkv|wmv|flv|heic|heif|mp3|wav|ogg|aac|wma|webm|ogv|mpe?g)\z/ix

    def initialize(seconds, rewrite, connect_to)
      @rewrite = rewrite
      @resolver = Resolver.new(connect_to)
      @client = Client.new(@resolver, Deadline.new(seconds))
    end

    def preview(url)
      link = Link.parse(url)
      return nil if link.nil? || link.path.match?(FILES)

      tags = tags_of(rewritten(link))
      tags.nil? ? nil : build(link, tags)
    end

    private

    # A site's front page is left where it is: the other host would not show it.
    def rewritten(link)
      host = @rewrite.fetch(link.host, "")
      host.empty? || link.target == "/" ? link : link.with_host(host)
    end

    def tags_of(link)
      response = @client.fetch(link, "GET")
      response.nil? || !response.page? ? nil : Page.meta(response.body)
    end

    def build(link, tags)
      title = Page.clean(tags.fetch("title", ""), MAX_TITLE)
      description = Page.clean(tags.fetch("description", ""), MAX_DESCRIPTION)
      return nil if title.empty? || description.empty?

      canonical = canonical_of(tags.fetch("url", ""))
      image = image_of(tags.fetch("image", ""))
      Preview.new(title, description, canonical.empty? ? link.to_s : canonical, image.empty? ? nil : image)
    end

    # The page's own address for itself, when it could be fetched, else "".
    def canonical_of(url)
      link = Link.parse(url)
      link.nil? || @resolver.route(link).nil? ? "" : link.to_s
    end

    # The image's URL when the server says it is one, else "".
    def image_of(url)
      link = Link.parse(url)
      return "" if link.nil?

      response = @client.fetch(link, "HEAD")
      return "" if response.nil? || response.status != 200

      IMAGE_TYPES.include?(response.type) ? link.to_s : ""
    end
  end
end
