# frozen_string_literal: true

require "spin_unfurl"

puts "version=#{SpinUnfurl::VERSION}"
puts "init_count=#{SpinUnfurl.init_count}"
puts "ascii=#{SpinUnfurl.label("ruby")}"
puts "trimmed=#{SpinUnfurl.label("  spinel  ")}"
puts "unicode=#{SpinUnfurl.label("ルビー ruby")}"
puts "tags=#{SpinUnfurl.join_tags(["ruby", "", "  ", "ルビー", nil, "native"])}"
puts "empty_tags=#{SpinUnfurl.join_tags([])}"

begin
  SpinUnfurl.label("   ")
  puts "blank_error=missed"
rescue ArgumentError => e
  puts "blank_error=#{e.message}"
end

begin
  SpinUnfurl.label(nil)
  puts "nil_error=missed"
rescue ArgumentError => e
  puts "nil_error=#{e.message}"
end
