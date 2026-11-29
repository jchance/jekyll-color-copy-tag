# Parses CSS colour strings (hex, rgb()/rgba(), hsl()/hsla(), named colours)
# and does the contrast maths. Nothing that fails to parse ever reaches HTML.
module Jekyll
  module ColorCopyTag
    module ColorParser
      # css is the normalised string that gets copied and rendered.
      # r, g, b are 0..255, a is 0..1.
      Color = Struct.new(:css, :r, :g, :b, :a)

      NAMED = {
        "aliceblue" => "f0f8ff", "antiquewhite" => "faebd7", "aqua" => "00ffff", "aquamarine" => "7fffd4",
        "azure" => "f0ffff", "beige" => "f5f5dc", "bisque" => "ffe4c4", "black" => "000000",
        "blanchedalmond" => "ffebcd", "blue" => "0000ff", "blueviolet" => "8a2be2", "brown" => "a52a2a",
        "burlywood" => "deb887", "cadetblue" => "5f9ea0", "chartreuse" => "7fff00", "chocolate" => "d2691e",
        "coral" => "ff7f50", "cornflowerblue" => "6495ed", "cornsilk" => "fff8dc", "crimson" => "dc143c",
        "cyan" => "00ffff", "darkblue" => "00008b", "darkcyan" => "008b8b", "darkgoldenrod" => "b8860b",
        "darkgray" => "a9a9a9", "darkgreen" => "006400", "darkgrey" => "a9a9a9", "darkkhaki" => "bdb76b",
        "darkmagenta" => "8b008b", "darkolivegreen" => "556b2f", "darkorange" => "ff8c00", "darkorchid" => "9932cc",
        "darkred" => "8b0000", "darksalmon" => "e9967a", "darkseagreen" => "8fbc8f", "darkslateblue" => "483d8b",
        "darkslategray" => "2f4f4f", "darkslategrey" => "2f4f4f", "darkturquoise" => "00ced1", "darkviolet" => "9400d3",
        "deeppink" => "ff1493", "deepskyblue" => "00bfff", "dimgray" => "696969", "dimgrey" => "696969",
        "dodgerblue" => "1e90ff", "firebrick" => "b22222", "floralwhite" => "fffaf0", "forestgreen" => "228b22",
        "fuchsia" => "ff00ff", "gainsboro" => "dcdcdc", "ghostwhite" => "f8f8ff", "gold" => "ffd700",
        "goldenrod" => "daa520", "gray" => "808080", "green" => "008000", "greenyellow" => "adff2f",
        "grey" => "808080", "honeydew" => "f0fff0", "hotpink" => "ff69b4", "indianred" => "cd5c5c",
        "indigo" => "4b0082", "ivory" => "fffff0", "khaki" => "f0e68c", "lavender" => "e6e6fa",
        "lavenderblush" => "fff0f5", "lawngreen" => "7cfc00", "lemonchiffon" => "fffacd", "lightblue" => "add8e6",
        "lightcoral" => "f08080", "lightcyan" => "e0ffff", "lightgoldenrodyellow" => "fafad2", "lightgray" => "d3d3d3",
        "lightgreen" => "90ee90", "lightgrey" => "d3d3d3", "lightpink" => "ffb6c1", "lightsalmon" => "ffa07a",
        "lightseagreen" => "20b2aa", "lightskyblue" => "87cefa", "lightslategray" => "778899", "lightslategrey" => "778899",
        "lightsteelblue" => "b0c4de", "lightyellow" => "ffffe0", "lime" => "00ff00", "limegreen" => "32cd32",
        "linen" => "faf0e6", "magenta" => "ff00ff", "maroon" => "800000", "mediumaquamarine" => "66cdaa",
        "mediumblue" => "0000cd", "mediumorchid" => "ba55d3", "mediumpurple" => "9370db", "mediumseagreen" => "3cb371",
        "mediumslateblue" => "7b68ee", "mediumspringgreen" => "00fa9a", "mediumturquoise" => "48d1cc",
        "mediumvioletred" => "c71585", "midnightblue" => "191970", "mintcream" => "f5fffa", "mistyrose" => "ffe4e1",
        "moccasin" => "ffe4b5", "navajowhite" => "ffdead", "navy" => "000080", "oldlace" => "fdf5e6",
        "olive" => "808000", "olivedrab" => "6b8e23", "orange" => "ffa500", "orangered" => "ff4500",
        "orchid" => "da70d6", "palegoldenrod" => "eee8aa", "palegreen" => "98fb98", "paleturquoise" => "afeeee",
        "palevioletred" => "db7093", "papayawhip" => "ffefd5", "peachpuff" => "ffdab9", "peru" => "cd853f",
        "pink" => "ffc0cb", "plum" => "dda0dd", "powderblue" => "b0e0e6", "purple" => "800080",
        "rebeccapurple" => "663399", "red" => "ff0000", "rosybrown" => "bc8f8f", "royalblue" => "4169e1",
        "saddlebrown" => "8b4513", "salmon" => "fa8072", "sandybrown" => "f4a460", "seagreen" => "2e8b57",
        "seashell" => "fff5ee", "sienna" => "a0522d", "silver" => "c0c0c0", "skyblue" => "87ceeb",
        "slateblue" => "6a5acd", "slategray" => "708090", "slategrey" => "708090", "snow" => "fffafa",
        "springgreen" => "00ff7f", "steelblue" => "4682b4", "tan" => "d2b48c", "teal" => "008080",
        "thistle" => "d8bfd8", "tomato" => "ff6347", "turquoise" => "40e0d0", "violet" => "ee82ee",
        "wheat" => "f5deb3", "white" => "ffffff", "whitesmoke" => "f5f5f5", "yellow" => "ffff00",
        "yellowgreen" => "9acd32"
      }.freeze

      NUMBER  = /[+-]?(?:\d+\.?\d*|\.\d+)/
      PERCENT = /\A(#{NUMBER})%\z/
      PLAIN   = /\A(#{NUMBER})\z/
      HUE     = /\A(#{NUMBER})(?:deg)?\z/i
      HEX     = /\A#(\h{3}|\h{4}|\h{6}|\h{8})\z/

      module_function

      # Returns a Color, or nil when the input is not a valid CSS colour.
      def parse(input)
        str = input.to_s.strip
        return nil if str.empty? || str.length > 100

        if str.start_with?("#")
          parse_hex(str)
        elsif (m = str.match(/\A([a-z]+)\((.*)\)\z/im))
          parse_function(m[1].downcase, m[2])
        elsif (hex = NAMED[str.downcase])
          from_hex(str.downcase, hex)
        end
      end

      def parse_hex(str)
        return nil unless (m = HEX.match(str))

        digits = m[1]
        digits = digits.chars.map { |c| c * 2 }.join if digits.length <= 4
        from_hex(str, digits)
      end

      def from_hex(css, digits)
        r, g, b, a = digits.scan(/../).map { |pair| pair.to_i(16) }
        Color.new(css, r, g, b, a ? a / 255.0 : 1.0)
      end

      def parse_function(name, body)
        return nil unless %w[rgb rgba hsl hsla].include?(name)

        if body.include?(",")
          return nil if body.include?("/")

          parts = body.split(",", -1).map(&:strip)
          return nil unless [3, 4].include?(parts.length)

          args = parts
          css = "#{name}(#{parts.join(', ')})"
        else
          main, alpha, extra = body.split("/", -1).map(&:strip)
          return nil if extra
          return nil if body.include?("/") && alpha.to_s.empty?

          args = main.to_s.split(/\s+/)
          return nil unless args.length == 3

          args << alpha if alpha
          css = "#{name}(#{args[0, 3].join(' ')}#{alpha ? " / #{alpha}" : ''})"
        end

        rgb = name.start_with?("rgb") ? rgb_values(args) : hsl_values(args)
        return nil unless rgb

        r, g, b, a = rgb
        Color.new(css, r, g, b, a)
      end

      def rgb_values(args)
        channels = args[0, 3].map do |arg|
          if (m = PERCENT.match(arg)) then clamp(m[1].to_f / 100 * 255, 0, 255)
          elsif (m = PLAIN.match(arg)) then clamp(m[1].to_f, 0, 255)
          end
        end
        alpha = alpha_value(args[3])
        return nil if channels.any?(&:nil?) || alpha.nil?

        channels + [alpha]
      end

      def hsl_values(args)
        return nil unless (hue = HUE.match(args[0]))

        sat = PERCENT.match(args[1])
        lig = PERCENT.match(args[2])
        alpha = alpha_value(args[3])
        return nil if sat.nil? || lig.nil? || alpha.nil?

        h = hue[1].to_f % 360
        s = clamp(sat[1].to_f, 0, 100) / 100
        l = clamp(lig[1].to_f, 0, 100) / 100
        c = (1 - (2 * l - 1).abs) * s
        x = c * (1 - ((h / 60) % 2 - 1).abs)
        m = l - c / 2
        r, g, b =
          case (h / 60).floor
          when 0 then [c, x, 0]
          when 1 then [x, c, 0]
          when 2 then [0, c, x]
          when 3 then [0, x, c]
          when 4 then [x, 0, c]
          else [c, 0, x]
          end
        [r, g, b].map { |v| (v + m) * 255 } + [alpha]
      end

      # nil means invalid; a missing alpha argument means opaque.
      def alpha_value(arg)
        return 1.0 if arg.nil?

        if (m = PERCENT.match(arg)) then clamp(m[1].to_f / 100, 0, 1)
        elsif (m = PLAIN.match(arg)) then clamp(m[1].to_f, 0, 1)
        end
      end

      def clamp(value, low, high)
        [[value, low].max, high].min
      end

      # WCAG relative luminance. Translucent colours are composited over white,
      # the most common page background.
      def luminance(color)
        r, g, b = [color.r, color.g, color.b].map do |channel|
          flat = channel * color.a + 255 * (1 - color.a)
          linear(flat / 255.0)
        end
        0.2126 * r + 0.7152 * g + 0.0722 * b
      end

      def linear(channel)
        channel <= 0.04045 ? channel / 12.92 : ((channel + 0.055) / 1.055)**2.4
      end

      def contrast(lum_a, lum_b)
        lighter, darker = [lum_a, lum_b].max, [lum_a, lum_b].min
        (lighter + 0.05) / (darker + 0.05)
      end

      def contrast_ratio(color_a, color_b)
        contrast(luminance(color_a), luminance(color_b))
      end

      def black?(color)
        lum = luminance(color)
        contrast(lum, 0.0) >= contrast(lum, 1.0)
      end

      # '#000' or 'white', whichever reads better on the colour.
      def text_color(color)
        black?(color) ? "#000" : "white"
      end

      # The contrast ratio of that best choice.
      def best_contrast(color)
        lum = luminance(color)
        [contrast(lum, 0.0), contrast(lum, 1.0)].max
      end

      # A slightly darker hex, used for the border on light colours.
      def darken(color)
        format("#%02X%02X%02X", *[color.r, color.g, color.b].map { |v| [v.to_i - 40, 0].max })
      end
    end
  end
end
