require "minitest/autorun"
require "minitest/mock"
require "liquid"
require "jekyll"
require "jekyll/color_copy_tag"

module ColorCopyTestHelper
  Site = Struct.new(:config)

  # Parses and renders a template with the color_copy tag, the way Jekyll does.
  # Returns the output. Warnings sent to Jekyll.logger are collected in @warnings.
  def render(template, assigns = {}, page: { "path" => "about.md" }, config: {}, registers: nil)
    @warnings = []
    registers ||= { site: Site.new(config), page: page }
    out = nil
    Jekyll.logger.stub(:warn, ->(*args) { @warnings << args.join(" ") }) do
      out = Liquid::Template.parse(template).render(assigns, registers: registers)
    end
    out
  end

  def tag(markup, **opts)
    render("{% color_copy #{markup} %}", opts.delete(:assigns) || {}, **opts)
  end
end
