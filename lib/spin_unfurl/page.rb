# frozen_string_literal: true

require "nokogiri"

module SpinUnfurl
  # What a page says about itself.
  module Page
    KEYS = %w[title url image description].freeze

    class << self
      # The OpenGraph values in a page's meta tags; later tags win, as in Rails.
      def meta(body)
        found = {}
        Nokogiri::HTML(utf8(body)).css("meta").each do |node|
          key = key_of(node)
          content = node["content"].to_s
          found[key] = content if KEYS.include?(key) && !content.strip.empty?
        end
        found
      end

      # Plain text: tags and entities read as a browser would, spaces and controls made
      # single spaces, cut to limit characters.
      def clean(value, limit)
        text = Nokogiri::HTML5.fragment(value).text.gsub(/[[:space:][:cntrl:]]+/, " ").strip
        text.length > limit ? "#{text[0, limit - 1]}…" : text
      end

      private

      def utf8(body)
        html = body.dup.force_encoding(Encoding::UTF_8)
        html.valid_encoding? ? html : html.scrub("")
      end

      # "title" for og:title, else "".
      def key_of(node)
        name = node["property"].to_s
        name = node["name"].to_s if name.empty?
        name.start_with?("og:") ? name.delete_prefix("og:") : ""
      end
    end
  end
end
