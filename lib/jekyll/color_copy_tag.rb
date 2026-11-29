require "erb"
require "liquid"
require "jekyll"
require_relative "color_copy_tag/version"
require_relative "color_copy_tag/color_parser"
require_relative "color_copy_tag/assets"

# Liquid tag that renders a clickable copy-to-clipboard button or swatch for a colour.
#
# Usage:
#   {% color_copy '#RRGGBB' %}           medium button (default)
#   {% color_copy '#RRGGBB', sm %}       small button
#   {% color_copy '#RRGGBB', lg %}       large button
#   {% color_copy '#RRGGBB', swatch %}   100x100 swatch (configurable)
#   {% color_copy 'rgb(10, 20, 30)' %}   hex (3/4/6/8 digits), rgb()/rgba(), hsl()/hsla() or a CSS colour name
#   {% color_copy page.color %}          an unquoted variable is looked up in the Liquid context
#
# The tag picks black or white text, whichever has the higher WCAG contrast
# ratio against the colour. Invalid colours log a warning and render a neutral,
# disabled placeholder instead of failing the build.
module Jekyll
  class ColorCopyTagLiquid < Liquid::Tag
    Parser = ColorCopyTag::ColorParser

    DEFAULT_COPIED_COLOR = "#2BB3B1".freeze
    DEFAULT_SWATCH_SIZE = 100
    MAX_SWATCH_SIZE = 2000
    FALLBACK_COLOR = Parser.parse("#E5E5E5")
    VARIABLE = /\A[\w-]+(?:\.[\w-]+|\[[^\]]+\])*\z/

    COPY_ICON = '<svg xmlns="http://www.w3.org/2000/svg" aria-hidden="true" focusable="false" viewBox="0 0 16 16" width="1em" height="1em" style="vertical-align: -0.125em; fill: currentColor;"><path fill-rule="evenodd" d="M4 2a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2zm2-1a1 1 0 0 0-1 1v8a1 1 0 0 0 1 1h8a1 1 0 0 0 1-1V2a1 1 0 0 0-1-1zM2 5a1 1 0 0 0-1 1v8a1 1 0 0 0 1 1h8a1 1 0 0 0 1-1v-1h1v1a2 2 0 0 1-2 2H2a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h1v1z"/></svg>'.freeze

    def initialize(tag_name, markup, tokens)
      super
      args = split_args(markup)
      first = args.shift.to_s.strip
      if first.empty?
        raise Liquid::SyntaxError, "color_copy: a colour is required, for example {% color_copy '#2BB3B1' %}"
      end

      @color_source = first
      @variable = nil
      if (quoted = first.match(/\A(['"])(.*)\1\z/m))
        @color_source = quoted[2]
      elsif Parser.parse(first).nil? && first.match?(VARIABLE)
        @variable = first
      end

      @type = "button"
      @size = "md"
      @swatch_width = nil
      @swatch_height = nil
      args.each do |part|
        case part.strip
        when "sm", "md", "lg"
          @size = part.strip
        when "swatch"
          @type = "swatch"
        when /\Aswatch_(\d+)x(\d+)\z/
          @type = "swatch"
          @swatch_width = Regexp.last_match(1)
          @swatch_height = Regexp.last_match(2)
        end
      end
    end

    def render(context)
      page_name = page_name(context)
      config = site_config(context)

      value = @variable ? context[@variable] : @color_source
      color = Parser.parse(value)
      warn_for(page_name, "invalid colour #{value.to_s.inspect}#{@variable ? " (from #{@variable})" : ''}; rendering a placeholder") unless color

      copied = Parser.parse(config["copied_color"].nil? ? DEFAULT_COPIED_COLOR : config["copied_color"])
      if copied.nil?
        warn_for(page_name, "invalid color_copy.copied_color #{config['copied_color'].to_s.inspect}; using #{DEFAULT_COPIED_COLOR}")
        copied = Parser.parse(DEFAULT_COPIED_COLOR)
      end

      width = swatch_size(@swatch_width || config["swatch_width"], "swatch_width", page_name)
      height = swatch_size(@swatch_height || config["swatch_height"], "swatch_height", page_name)

      html = +""
      html << assets(context)
      html << (@type == "swatch" ? render_swatch(color, copied, width, height) : render_button(color, copied))
      html
    end

    private

    # Splits on commas that are outside quotes and parentheses.
    def split_args(markup)
      args = []
      current = +""
      depth = 0
      quote = nil
      markup.to_s.each_char do |char|
        if quote
          quote = nil if char == quote
          current << char
        elsif char == "'" || char == '"'
          quote = char
          current << char
        elsif char == "("
          depth += 1
          current << char
        elsif char == ")"
          depth -= 1 if depth.positive?
          current << char
        elsif char == "," && depth.zero?
          args << current.strip
          current = +""
        else
          current << char
        end
      end
      args << current.strip
      args.length == 1 && args.first.empty? ? [] : args
    end

    def h(value)
      ERB::Util.html_escape(value.to_s)
    end

    def page_name(context)
      page = context.registers[:page]
      name = page.respond_to?(:[]) ? (page["path"] || page["url"] || page["name"]) : nil
      name.to_s.empty? ? "unknown page" : name.to_s
    rescue StandardError
      "unknown page"
    end

    def site_config(context)
      site = context.registers[:site]
      config = site.respond_to?(:config) ? site.config["color_copy"] : nil
      config.is_a?(Hash) ? config : {}
    end

    def warn_for(page_name, message)
      Jekyll.logger.warn("color_copy:", "#{page_name}: #{message}")
    end

    def swatch_size(value, key, page_name)
      return DEFAULT_SWATCH_SIZE if value.nil?

      match = value.to_s.strip.match(/\A(\d+)(?:px)?\z/)
      size = match && match[1].to_i
      return size if size && size.between?(1, MAX_SWATCH_SIZE)

      warn_for(page_name, "invalid #{key} #{value.to_s.inspect} (use a whole number of pixels from 1 to #{MAX_SWATCH_SIZE}); using #{DEFAULT_SWATCH_SIZE}")
      DEFAULT_SWATCH_SIZE
    end

    # The style, live region and script go out once per rendered template.
    def assets(context)
      return "" if context.registers[:color_copy_assets_emitted]

      context.registers[:color_copy_assets_emitted] = true
      ColorCopyTag::Assets.html
    end

    def render_button(color, copied)
      valid = !color.nil?
      color ||= FALLBACK_COLOR
      black = Parser.black?(color)
      padding, font_size, icon_spacing =
        case @size
        when "sm" then ["0.2rem 0.45rem", "0.75rem", "0.3em"]
        when "lg" then ["0.8rem 1.45rem", "1rem", "0.5em"]
        else ["0.5rem 1rem", "0.875rem", "0.35em"]
        end

      style = [
        "padding: #{padding}",
        "background: #{color.css}",
        "color: #{Parser.text_color(color)}",
        black ? "border: 1px solid #{Parser.darken(color)}" : "border: none",
        "border-radius: 4px",
        "cursor: #{valid ? 'pointer' : 'not-allowed'}",
        "font-size: #{font_size}",
        "font-weight: 500"
      ].join("; ")

      classes = "color-copy-btn color-copy-btn--#{@size}"
      return %(<button type="button" class="#{h classes} color-copy-btn--invalid" disabled aria-label="Invalid colour" style="#{h style}">Invalid colour</button>) unless valid

      [
        %(<button type="button" class="#{h classes}" #{copy_attributes(color, copied)} style="#{h style}">),
        %(<span class="color-copy-icon" aria-hidden="true" style="margin-right: #{icon_spacing}">#{COPY_ICON}</span>),
        %(<span class="color-copy-label">#{h color.css}</span></button>)
      ].join
    end

    def render_swatch(color, copied, width, height)
      valid = !color.nil?
      color ||= FALLBACK_COLOR
      black = Parser.black?(color)

      swatch_style = [
        "width: #{width}px",
        "height: #{height}px",
        "box-sizing: content-box",
        "margin: 0",
        "padding: 0",
        "background: #{color.css}",
        "border: #{black ? "1px solid #{Parser.darken(color)}" : 'none'}",
        "border-radius: 4px",
        "cursor: #{valid ? 'pointer' : 'not-allowed'}",
        "position: relative",
        "display: inline-flex",
        "align-items: flex-end",
        "justify-content: flex-end",
        "line-height: 1",
        "vertical-align: top"
      ].join("; ")

      label_style = [
        "color: #{Parser.text_color(color)}",
        "font-size: 0.65rem",
        "font-weight: 600",
        "padding: 4px 6px",
        "background: rgba(0, 0, 0, 0.1)",
        "border-radius: 2px",
        "line-height: 1"
      ].join("; ")

      unless valid
        return [
          %(<button type="button" class="color-copy-swatch color-copy-btn--invalid" disabled aria-label="Invalid colour" style="#{h swatch_style}">),
          %(<span class="color-copy-label" style="#{h label_style}">Invalid colour</span></button>)
        ].join
      end

      [
        %(<button type="button" class="color-copy-swatch" #{copy_attributes(color, copied)} title="Click to copy #{h color.css}" style="#{h swatch_style}">),
        %(<span class="color-copy-label" style="#{h label_style}">#{h color.css}</span></button>)
      ].join
    end

    def copy_attributes(color, copied)
      [
        "data-color-copy-button",
        %(data-color="#{h color.css}"),
        %(data-copied-color="#{h copied.css}"),
        %(data-copied-text="#{h Parser.text_color(copied)}"),
        %(aria-label="Copy #{h color.css}")
      ].join(" ")
    end
  end
end

Liquid::Template.register_tag("color_copy", Jekyll::ColorCopyTagLiquid)
