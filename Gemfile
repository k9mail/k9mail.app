source "https://rubygems.org"

# GitHub Pages pins Jekyll and the plugins used by the published site.
gem "github-pages", group: :jekyll_plugins
# Octokit loads its retry middleware separately with Faraday 2.
gem "faraday-retry", "~> 2.0"
gem "jekyll-compose", "~> 0.12", group: :jekyll_plugins
gem "bundler-audit", "~> 0.9", group: :test, require: false

platforms :windows do
  gem "tzinfo-data"
  gem "wdm", "~> 0.2.0"
end
