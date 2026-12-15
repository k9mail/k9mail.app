# frozen_string_literal: true

require "addressable/uri"
require "json"
require "nokogiri"
require "set"

# Check the production output without depending on external sites or a running server.
root_dir = File.expand_path("..", __dir__)
Dir.chdir(ARGV.fetch(0, File.join(root_dir, "_site")))
host = File.read(File.join(root_dir, "CNAME")).strip
files = Dir.glob("**/*", File::FNM_DOTMATCH).select { |path| File.file?(path) }.to_set
errors = []

%w[index.html 404.html about.html blog.html community.html contribute.html download.html
   team.html privacy.html documentation/index.html go/donate.html go/push-info.html].each do |path|
  errors << "Missing page: #{path}" unless files.include?(path)
end

association = ".well-known/microsoft-identity-association.json"
unless JSON.parse(File.read(association)) == JSON.parse(File.read(File.join(root_dir, association)))
  errors << "Published #{association} differs from source"
end

references = []
assets = []
files.grep(/\.css\z/).each do |path|
  css = File.read(path)
  errors << "#{path}: compile imports into the local stylesheet" if css.match?(/@import\b/i)
  css.scan(/url\(\s*["']?([^"')]+)["']?\s*\)/i) do |url|
    assets << [path, url.first.strip]
  end
end

sitemap = Set.new
{ "feed.xml" => "feed", "sitemap.xml" => "urlset" }.each do |path, root|
  xml = Nokogiri::XML(File.binread(path)) { |config| config.strict.nonet }
  errors << "Unexpected root in #{path}" unless xml.root.name == root
  xml.remove_namespaces!
  links = xml.xpath("/urlset/url/loc | /feed/entry/link/@href")
  errors << "No entries in #{path}" if links.empty?
  links.each { |link| references << [path, link.text] }
  sitemap.merge(links.map(&:text)) if root == "urlset"
end

def check_metadata(doc, path, canonical, errors)
  fields = %w[description og:title og:description og:url og:site_name og:locale og:type
              og:image og:image:alt og:image:width og:image:height twitter:card
              twitter:title twitter:description twitter:image twitter:image:alt]
  meta = fields.to_h do |name|
    nodes = doc.css("meta[name='#{name}'], meta[property='#{name}']")
    value = nodes.first&.[]("content").to_s.strip
    errors << "#{path}: expected one nonempty #{name}" unless nodes.one? && !value.empty?
    [name, value]
  end
  %w[title description image image:alt].each do |key|
    errors << "#{path}: inconsistent #{key}" unless meta["og:#{key}"] == meta["twitter:#{key}"]
  end
  errors << "#{path}: description mismatch" unless meta["description"] == meta["og:description"]
  errors << "#{path}: incorrect og:url" unless meta["og:url"] == canonical
  data = JSON.parse(doc.at_css('script[type="application/ld+json"]')&.text || "{}")
  errors << "#{path}: incorrect structured data" unless data["url"] == canonical && data["@type"]
  if doc.at_css("article.article")
    unless meta["og:type"] == "article" && data["@type"] == "BlogPosting" && data["datePublished"]
      errors << "#{path}: incomplete post metadata"
    end
  end
  meta
end

ids = {}
indexable = Set.new
titles = Set.new
descriptions = Set.new
files.grep(/\.html\z/).each do |path|
  doc = Nokogiri::HTML5(File.binread(path), nil, "UTF-8")
  canonical = doc.at_css('link[rel="canonical"]')&.[]("href")
  errors << "#{path}: expected one canonical URL" unless canonical && doc.css('link[rel="canonical"]').one?
  noindex = doc.at_css('meta[name="robots"][content~="noindex"]')
  if (redirect = doc.at_css("meta[http-equiv='refresh']"))
    unless noindex && redirect["content"] == "0; url=#{canonical}" && doc.at_css("a")&.[]("href") == canonical
      errors << "#{path}: inconsistent redirect"
    end
  else
    expected = "https://#{host}/#{path.delete_suffix('index.html')}"
    errors << "#{path}: expected canonical #{expected}" unless canonical == expected
    errors << "#{path}: unexpected indexing policy" unless !!noindex == (path == "404.html")
    indexable << expected unless noindex
    meta = check_metadata(doc, path, expected, errors)
    title = doc.css("title")
    unless title.one? && !title.text.strip.empty? && titles.add?(title.text.strip)
      errors << "#{path}: missing or duplicate title"
    end
    errors << "#{path}: duplicate description" unless descriptions.add?(meta["description"])
    assets << [path, meta["og:image"]]
    image = Addressable::URI.parse(meta["og:image"]).path.to_s.delete_prefix("/")
    if image.end_with?(".png") && files.include?(image)
      dimensions = File.binread(image, 8, 16).unpack("N2")
      unless dimensions == [meta["og:image:width"].to_i, meta["og:image:height"].to_i]
        errors << "#{path}: incorrect sharing image dimensions"
      end
    end
    errors << "#{path}: expected a single main heading" unless doc.css("main h1").size == 1
    errors << "#{path}: missing image alt attribute" if doc.at_css("img:not([alt])")
    errors << "#{path}: missing image dimensions" if doc.at_css("img:not([width]), img:not([height])")
    gallery = doc.css("a.image-link")
    unless gallery.any? == !!doc.at_css("dialog.lightbox") && gallery.any? == !!doc.at_css('script[src$="/lightbox.js"]')
      errors << "#{path}: image links and viewer must appear together"
    end
    gallery.each do |link|
      assets << [path, link["href"]]
      label = link["aria-labelledby"]
      caption = label ? doc.at_xpath("//*[@id=$id]", nil, { id: label })&.text : link.at_css("img")&.[]("alt")
      errors << "#{path}: missing image viewer caption" if caption.to_s.strip.empty?
    end
    errors << "#{path}: unrendered image markup" if doc.at_css("main")&.text&.match?(/<img\s|!\[[^\]]*\]\(/)
    doc.css("main h1, main h2, main h3, main h4, main h5, main h6").each_cons(2) do |a, b|
      errors << "#{path}: skipped heading level" if b.name[1].to_i > a.name[1].to_i + 1
    end
  end
  errors << "#{path}: unexpected inline script" if doc.at_css('script:not([src]):not([type="application/ld+json"])')
  doc.css("[src], [poster], object[data], link[href], use[href]").each do |node|
    next if node.name == "link" && node["rel"] == "canonical"

    assets << [path, node["src"] || node["href"] || node["poster"] || node["data"]]
  end
  doc.css("[srcset]").each do |node|
    node["srcset"].split(",").each { |entry| assets << [path, entry.split.first] }
  end
  anchors = doc.css("[id]").map { |node| node["id"] }
  ids[path] = anchors.to_set
  anchors.tally.each { |id, count| errors << "#{path}: duplicate id #{id}" if count > 1 }
  %w[aria-controls aria-labelledby popovertarget].each do |attribute|
    doc.css("[#{attribute}]").each do |node|
      node[attribute].split.each do |id|
        errors << "#{path}: missing #{attribute} target #{id}" unless ids[path].include?(id)
      end
    end
  end
  doc.css("a[href], link[rel='canonical']").each { |node| references << [path, node["href"]] }
end

errors << "Sitemap mismatch: #{(sitemap ^ indexable).to_a}" unless sitemap == indexable
assets.uniq.each do |source, ref|
  url = Addressable::URI.join("https://#{host}/#{source}", ref.to_s)
  errors << "#{source}: external resource #{ref}" unless url.origin == "https://#{host}"
  references << [source, ref]
end

references.uniq.each do |source, ref|
  if ref.to_s.strip.empty?
    errors << "#{source}: empty link or asset URL"
    next
  end

  url = Addressable::URI.join("https://#{host}/#{source}", ref)
  next unless url.host == host

  path = Addressable::URI.unencode(url.path).delete_prefix("/")
  # The two historical app changelogs are outside this repository.
  next if %w[k-9/changelog_5.8-MAINT_branch.xml k-9/changelog_6.0-MAINT_branch.xml].include?(path)

  candidates = if path.empty? || path.end_with?("/")
                 ["#{path}index.html"]
               else
                 [path, "#{path}.html", "#{path}/index.html"]
               end
  target = candidates.find { |name| files.include?(name) }
  fragment = Addressable::URI.unencode(url.fragment.to_s)
  if target.nil?
    errors << "#{source}: missing target #{ref}"
  elsif !fragment.empty? && ids.key?(target) && !ids[target].include?(fragment)
    errors << "#{source}: missing anchor #{ref}"
  end
end

abort errors.join("\n") unless errors.empty?
puts "Checked #{ids.size} HTML files, #{indexable.size} indexable pages, local assets, feed, sitemap and identity association."
