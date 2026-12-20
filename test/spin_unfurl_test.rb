# frozen_string_literal: true

require "socket"
require "spin_unfurl"

# A small web server in this process. page.test and img.test reach it through connect_to;
# every other name goes through the real address check.
PAGE = <<~HTML
  <html><head>
    <meta property="og:title" content="A &amp;amp; B &lt;b&gt;bold&lt;/b&gt;">
    <meta property="og:description" content="  Line one
      line two  ">
    <meta property="og:image" content="http://img.test/logo.png">
    <meta property="og:url" content="http://page.test/page">
  </head><body>Hello</body></html>
HTML

# The head of a page with the given tags.
def page(title, description, extra)
  "<meta property=\"og:title\" content=\"#{title}\"><meta name=\"og:description\" content=\"#{description}\">#{extra}"
end

def reply(socket, status, type, body)
  socket.write("HTTP/1.1 #{status} X\r\nContent-Type: #{type}\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
end

def redirect(socket, location)
  socket.write("HTTP/1.1 302 Found\r\nLocation: #{location}\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
end

# PAGE in chunks, each under the size line the block gives it.
def chunked(socket)
  socket.write("HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nTransfer-Encoding: chunked\r\nConnection: close\r\n\r\n")
  PAGE.scan(/.{1,40}/m).each { |part| socket.write("#{yield part}\r\n#{part}\r\n") }
  socket.write("0\r\n\r\n")
end

# A page that never ends: past the size limit the client hangs up.
def endless(socket)
  socket.write("HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nConnection: close\r\n\r\n#{PAGE}")
  filler = "<p>#{"x" * 65_536}</p>"
  200.times { socket.write(filler) }
end

HTML_PAGES = {
  "/page" => PAGE,
  "/page?q=1" => PAGE,
  "/photo.JPG?x=1" => PAGE,
  "/bare" => "<html><head><title>Bare</title></head></html>",
  "/no-image" => page("T", "D", "<meta property=\"og:image\" content=\"http://img.test/plain\">"),
  "/private-links" => page("T", "D", "<meta property=\"og:url\" content=\"http://10.0.0.1/\">" \
                                     "<meta property=\"og:image\" content=\"http://127.0.0.1/logo.png\">"),
  "/long" => page("t" * 400, "d" * 700, "")
}.freeze

REDIRECTS = {
  "/to-page" => "page",
  "/to-private" => "http://127.0.0.1/page",
  "/to-localhost" => "http://localhost/page",
  "/to-mapped" => "http://[::ffff:10.0.0.1]/page",
  "/to-file" => "file:///etc/passwd",
  "/loop" => "/loop"
}.freeze

# Responses written byte for byte.
RAW = {
  "/big" => "HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nContent-Length: 9999999\r\n\r\n",
  "/big-head" => "HTTP/1.1 200 OK\r\nX-Filler: #{"x" * 40_000}\r\n\r\n"
}.freeze

def route(socket, target)
  if HTML_PAGES.key?(target)
    reply(socket, 200, "text/html; charset=utf-8", HTML_PAGES[target])
  elsif REDIRECTS.key?(target)
    redirect(socket, REDIRECTS[target])
  elsif RAW.key?(target)
    socket.write(RAW[target])
  else
    special(socket, target)
  end
end

def special(socket, target)
  case target
  when "/chunked" then chunked(socket) { |part| part.bytesize.to_s(16) }
  when "/bad-chunk" then chunked(socket) { "-2" }
  when "/logo.png" then reply(socket, 200, "image/png", "")
  when "/plain" then reply(socket, 200, "text/plain", PAGE)
  when "/endless" then endless(socket)
  when "/slow" then sleep 3
  else reply(socket, 404, "text/plain", "")
  end
end

def answer(socket)
  head = +""
  head << socket.readpartial(4096) until head.include?("\r\n\r\n")
  route(socket, head.split(" ", 3)[1].to_s)
rescue IOError, SystemCallError
  nil
ensure
  socket.close
end

server = TCPServer.new("127.0.0.1", 0)
PORT = server.addr[1]
Thread.new do
  loop do
    client = server.accept
    Thread.new(client) { |socket| answer(socket) }
  end
rescue IOError, SystemCallError
  nil
end

LOCAL = {"page.test" => "127.0.0.1:#{PORT}", "img.test" => "127.0.0.1:#{PORT}"}.freeze

def preview(url) = SpinUnfurl.preview(url, deadline: 2, connect_to: LOCAL)

def show(label, preview)
  return puts "#{label}: nil" if preview.nil?

  puts "#{label}: #{preview.title} | #{preview.description} | #{preview.url} | #{preview.image.inspect}"
end

puts "version=#{SpinUnfurl::VERSION}"
puts "init_count=#{SpinUnfurl.init_count}"

puts "-- parse"
["http://example.com", "HTTPS://Example.COM./a?b=1#c", "  http://example.com:80/x  ", "http://example.com:/x",
 "http://example.com?q=1", "http://[2001:4860::8888]:80/", "http://example.com/ü"].each do |url|
  link = SpinUnfurl::Link.parse(url)
  puts link.nil? ? "#{url.inspect} nil" : "#{url.strip} -> #{link} host=#{link.host} port=#{link.port}"
end
["", "not a link", "ftp://example.com/", "javascript:alert(1)", "//example.com", "http://", "http://ada@example.com/",
 "http://example.com:8080/", "https://example.com:80/", "http://exa mple.com/", "http://-a.com/", "http://a..com/",
 "http://[::1/", "http://[example.com]/", "http://example.com/a b", "http://bücher.example/",
 "http://example.com/#{"a" * 2000}"].each do |url|
  puts "<#{url[0, 40]}> #{SpinUnfurl::Link.parse(url).nil? ? "nil" : "PARSED"}"
end

puts "-- follow"
base = SpinUnfurl::Link.parse("https://example.com/a/b?c=1")
["d", "/d", "//other.example/d", "http://other.example/", "", "mailto:ada@example.com", "file:///etc/passwd"].each do |location|
  puts "#{location.inspect} -> #{base.follow(location) || "nil"}"
end

puts "-- address"
["8.8.8.8", "1.1.1.1", "100.128.0.1", "172.32.0.1", "0.0.0.0", "10.1.2.3", "100.64.0.1", "127.0.0.1", "169.254.169.254",
 "168.63.129.16", "172.16.0.1", "172.31.255.255", "192.168.1.1", "198.18.0.1", "224.0.0.1", "255.255.255.255",
 "256.1.1.1", "127.1", "2130706433", "", "example.com",
 "2001:4860:4860::8888", "2606:4700::1111", "::ffff:8.8.8.8", "64:ff9b::808:808", "::", "::1", "::8.8.8.8",
 "fe80::1", "fe80::1%lo0", "fc00::1", "fd12::1", "ff02::1", "::ffff:127.0.0.1", "::ffff:7f00:1", "64:ff9b::a00:1",
 "2001:db8::1", "2001::1", "2002:a00:1::1", "3fff::1", "1::2::3", "1:2:3", "12345::", "g::1", "::1.2.3"].each do |ip|
  puts "#{ip.inspect} #{SpinUnfurl::Address.public?(ip) ? "public" : "refused"}"
end

puts "-- preview"
show "page", preview("http://page.test/page")
show "chunked", preview("http://page.test/chunked")
show "redirect", preview("http://page.test/to-page")
show "no image", preview("http://page.test/no-image")
show "private links", preview("http://page.test/private-links")
long = preview("http://page.test/long")
puts "long: #{long.title.length} #{long.description.length} #{long.title.end_with?("…")}"
rewrite = {"other.test" => "page.test"}
show "rewrite", SpinUnfurl.preview("http://other.test/page?q=1", deadline: 2, rewrite: rewrite, connect_to: LOCAL)
puts "twitter=#{SpinUnfurl::TWITTER["x.com"]}"

puts "-- nothing to show"
["plain", "bare", "missing", "photo.JPG?x=1", "bad-chunk", "loop", "endless", "big", "big-head", "to-private",
 "to-localhost", "to-mapped", "to-file"].each do |name|
  show name, preview("http://page.test/#{name}")
end
["ftp://page.test/page", "javascript:alert(1)", "http://page.test:8080/page", "http://ada@page.test/page", "not a link",
 "https://page.test/page"].each { |url| show url, preview(url) }

puts "-- private addresses"
["http://127.0.0.1/page", "http://10.1.2.3/", "http://169.254.169.254/latest/meta-data/", "http://0.0.0.0/",
 "http://192.168.1.1/", "http://100.64.0.1/", "http://[::1]/", "http://[fe80::1]/", "http://[fc00::1]/",
 "http://[::ffff:127.0.0.1]/", "http://[::ffff:7f00:1]/", "http://[64:ff9b::a00:1]/", "http://[2001:db8::1]/",
 "http://2130706433/", "http://127.1/", "http://localhost/page"].each do |url|
  show url, SpinUnfurl.preview(url, deadline: 2)
end

puts "-- deadline"
started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
slow = Thread.new { SpinUnfurl.preview("http://page.test/slow", deadline: 1, connect_to: LOCAL) }
sleep 0.2
quick = preview("http://page.test/page")
quick_at = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
show "slow", slow.value
slow_at = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
puts "a slow preview holds up nobody: #{!quick.nil? && quick_at < 1}"
puts "gave up at the deadline: #{slow_at >= 0.9 && slow_at < 2.5}"
