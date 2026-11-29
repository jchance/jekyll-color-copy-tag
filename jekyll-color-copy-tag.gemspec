require_relative "lib/jekyll/color_copy_tag/version"

Gem::Specification.new do |spec|
  spec.name          = "jekyll-color-copy-tag"
  spec.version       = Jekyll::ColorCopyTag::VERSION
  spec.require_paths = ["lib"]
  spec.authors       = ["Jason Chance"]
  spec.email         = ["jason@jasonchance.com"]
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 3.0"

  spec.summary       = "A Jekyll Liquid tag for clickable hex color copy buttons and paint swatches"
  spec.description   = "Renders clickable buttons and swatches to copy hex colors to clipboard. Automatically selects black or white text using WCAG contrast math. Includes custom SVG icons, no dependencies."
  spec.homepage      = "https://jasonchance.com/projects/jekyll-color-copy-tag/"
  spec.metadata = {
    "homepage_uri"    => "https://jasonchance.com/projects/jekyll-color-copy-tag/",
    "source_code_uri" => "https://github.com/jchance/jekyll-color-copy-tag",
    "changelog_uri"   => "https://github.com/jchance/jekyll-color-copy-tag/blob/master/CHANGELOG.md"
  }

  spec.files = Dir["lib/**/*", "README.md", "LICENSE.txt", "CHANGELOG.md"].reject { |f| File.directory?(f) }

  spec.add_runtime_dependency "jekyll", ">= 3.5", "< 5"
end
