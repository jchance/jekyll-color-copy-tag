require_relative "test_helper"

class ColorCopyTagTest < Minitest::Test
  include ColorCopyTestHelper

  def test_button_rendering
    out = tag("'#0D2B45'")
    assert_includes out, '<button type="button" class="color-copy-btn color-copy-btn--md"'
    assert_includes out, 'data-color="#0D2B45"'
    assert_includes out, 'aria-label="Copy #0D2B45"'
    assert_includes out, "background: #0D2B45"
    assert_includes out, "color: white"
    refute_includes out, "onclick"
    assert_empty @warnings
  end

  def test_unquoted_hex_still_works
    out = tag("#FF6B6B")
    assert_includes out, 'data-color="#FF6B6B"'
  end

  def test_button_sizes
    assert_includes tag("'#0D2B45', sm"), "color-copy-btn--sm"
    assert_includes tag("'#0D2B45', sm"), "padding: 0.2rem 0.45rem"
    assert_includes tag("'#0D2B45', lg"), "color-copy-btn--lg"
    assert_includes tag("'#0D2B45', md"), "color-copy-btn--md"
  end

  def test_swatch_is_a_button
    out = tag("'#0D2B45', swatch")
    assert_includes out, '<button type="button" class="color-copy-swatch"'
    assert_includes out, "data-color-copy-button"
    assert_includes out, 'aria-label="Copy #0D2B45"'
    assert_includes out, "width: 100px"
    assert_includes out, "height: 100px"
    refute_includes out, "<div"
    refute_includes out, "onclick"
  end

  def test_swatch_custom_dimensions
    out = tag("'#0D2B45', swatch_200x150")
    assert_includes out, "width: 200px"
    assert_includes out, "height: 150px"
  end

  def test_swatch_dimensions_from_config
    out = tag("'#0D2B45', swatch", config: { "color_copy" => { "swatch_width" => 64, "swatch_height" => "48" } })
    assert_includes out, "width: 64px"
    assert_includes out, "height: 48px"
  end

  def test_bad_config_values_fall_back_and_warn
    cfg = { "color_copy" => { "swatch_width" => "100px;x", "swatch_height" => -5, "copied_color" => '"><script>alert(1)</script>' } }
    out = tag("'#0D2B45', swatch", config: cfg)
    assert_includes out, "width: 100px"
    assert_includes out, "height: 100px"
    assert_includes out, 'data-copied-color="#2BB3B1"'
    refute_includes out, "alert(1)"
    assert_equal 3, @warnings.size
  end

  def test_copied_color_config_and_feedback_text_contrast
    out = tag("'#0D2B45'")
    assert_includes out, 'data-copied-color="#2BB3B1"'
    # White on #2BB3B1 is only 2.57:1, so feedback text must be black.
    assert_includes out, 'data-copied-text="#000"'
    dark = tag("'#FFFFFF'", config: { "color_copy" => { "copied_color" => "#000080" } })
    assert_includes dark, 'data-copied-color="#000080"'
    assert_includes dark, 'data-copied-text="white"'
  end

  def test_text_color_from_contrast
    assert_includes tag("'#FFFFFF'"), "color: #000"
    assert_includes tag("'#000000'"), "color: white"
    assert_includes tag("'#2BB3B1'"), "color: #000"
  end

  def test_shorthand_hex_does_not_raise
    out = tag("'#fff'")
    assert_includes out, 'data-color="#fff"'
    assert_includes out, "color: #000"
    assert_empty @warnings
    assert_includes tag("'#abc'"), 'data-color="#abc"'
  end

  def test_named_color
    out = tag("'red'")
    assert_includes out, 'data-color="red"'
    assert_includes out, "background: red"
    assert_includes tag("'RebeccaPurple'"), 'data-color="rebeccapurple"'
    assert_empty @warnings
  end

  def test_alpha_hex_is_kept
    out = tag("'#00000080'")
    assert_includes out, 'data-color="#00000080"'
    assert_includes out, "background: #00000080"
    assert_empty @warnings
  end

  def test_rgb_with_commas_survives_markup_parsing
    out = tag("'rgb(10,20,30)', sm")
    assert_includes out, 'data-color="rgb(10, 20, 30)"'
    assert_includes out, "color-copy-btn--sm"
    unquoted = tag("rgb(10, 20, 30), lg")
    assert_includes unquoted, 'data-color="rgb(10, 20, 30)"'
    assert_includes unquoted, "color-copy-btn--lg"
    assert_empty @warnings
  end

  def test_rgba_hsl_and_space_syntax
    assert_includes tag("'rgba(10,20,30,0.5)'"), 'data-color="rgba(10, 20, 30, 0.5)"'
    assert_includes tag("'rgb(10 20 30 / 50%)'"), 'data-color="rgb(10 20 30 / 50%)"'
    assert_includes tag("'hsl(120, 50%, 40%)'"), 'data-color="hsl(120, 50%, 40%)"'
    assert_includes tag("'hsl(120deg 50% 40% / 0.3)'"), 'data-color="hsl(120deg 50% 40% / 0.3)"'
    assert_includes tag("'HSLA(120,50%,40%,.3)'"), 'data-color="hsla(120, 50%, 40%, .3)"'
    assert_empty @warnings
  end

  def test_invalid_colors_warn_and_render_fallback
    ["#zzzzzz", "notacolor", "#12345", "rgb(1,2)", "rgb(1 2 3 4)", "hsl(1,2,3)", "#fff);alert(1);//"].each do |bad|
      out = tag("'#{bad}'")
      assert_includes out, "color-copy-btn--invalid", bad
      assert_includes out, "Invalid colour", bad
      assert_includes out, "disabled", bad
      refute_includes out, "alert(1)", bad
      refute_includes out, "onclick", bad
      assert_equal 1, @warnings.size, bad
      assert_includes @warnings.first, "about.md", bad
      assert_includes @warnings.first, bad, bad
    end
  end

  def test_invalid_swatch_falls_back
    out = tag("'bogus', swatch")
    assert_includes out, "color-copy-swatch"
    assert_includes out, "color-copy-btn--invalid"
    refute_includes out, "bogus"
  end

  def test_no_inline_handlers_or_unused_attributes
    out = tag("'#0D2B45'")
    refute_includes out, "onclick"
    refute_includes out, "data-copy-icon"
    refute_includes out, "data-copied-icon"
  end

  def test_missing_argument_raises_syntax_error
    err = assert_raises(Liquid::SyntaxError) { Liquid::Template.parse("{% color_copy %}") }
    assert_match(/color_copy/, err.message)
    assert_raises(Liquid::SyntaxError) { Liquid::Template.parse("{% color_copy , sm %}") }
  end

  def test_bare_variable_is_resolved
    out = tag("page.color", assigns: { "page" => { "color" => "#336699" } })
    assert_includes out, 'data-color="#336699"'
    out = tag("brand, sm", assigns: { "brand" => "teal" })
    assert_includes out, 'data-color="teal"'
    assert_empty @warnings
  end

  def test_quoted_strings_stay_literal
    out = tag("'page.color'", assigns: { "page" => { "color" => "#336699" } })
    assert_includes out, "color-copy-btn--invalid"
    refute_includes out, "#336699"
  end

  def test_undefined_variable_warns
    out = tag("page.nope")
    assert_includes out, "color-copy-btn--invalid"
    assert_equal 1, @warnings.size
    assert_includes @warnings.first, "page.nope"
  end

  def test_assets_emitted_once_per_render
    out = render("{% color_copy '#fff' %}{% color_copy '#000', swatch %}{% color_copy 'red', sm %}")
    assert_equal 1, out.scan("<script>").size
    assert_equal 1, out.scan("<style>").size
    assert_equal 1, out.scan('role="status"').size
    assert_equal 3, out.scan("<button type=\"button\"").size
  end

  def test_assets_emitted_once_without_a_page
    out = render("{% color_copy '#fff' %}{% color_copy '#000' %}", registers: {})
    assert_equal 1, out.scan("<script>").size
  end

  def test_page_data_is_not_mutated
    page = { "path" => "a.md" }
    render("{% color_copy '#fff' %}", page: page)
    assert_equal({ "path" => "a.md" }, page)
  end

  def test_separate_renders_each_get_assets_but_script_is_idempotent
    first = tag("'#fff'")
    second = tag("'#000'")
    assert_includes first, "<script>"
    assert_includes second, "<script>"
    assert_includes first, "__colorCopyReady"
  end

  def test_live_region_and_hidden_styles
    out = tag("'#fff'")
    assert_includes out, 'role="status"'
    assert_includes out, "data-color-copy-status"
    assert_match(/\.color-copy-status\s*\{[^}]*clip/, out)
  end

  def test_script_contents
    out = tag("'#fff'")
    script = out[%r{<script>(.*)</script>}m, 1]
    assert_includes script, "document.addEventListener('click'"
    assert_includes script, "closest('[data-color-copy-button]')"
    assert_includes script, "execCommand('copy')"
    assert_includes script, "isSecureContext"
    assert_includes script, "Copy failed"
    refute_includes script, "innerHTML = originalInnerHTML"
  end

  def test_script_is_valid_javascript
    skip "node not installed" unless system("which node > /dev/null 2>&1")
    script = tag("'#fff'")[%r{<script>(.*)</script>}m, 1]
    require "tmpdir"
    Dir.mktmpdir do |dir|
      path = File.join(dir, "s.js")
      File.write(path, script)
      assert system("node", "--check", path), "script failed node --check"
    end
  end

  def test_all_interpolated_values_are_escaped
    out = tag("'#0D2B45'")
    # Only validated colour strings, class names and integers appear in attributes.
    out.scan(/(\w[\w-]*)="([^"]*)"/).each do |_name, value|
      refute_match(/[<>]/, value)
    end
  end
end

class ColorCopyMarkdownTest < Minitest::Test
  include ColorCopyTestHelper

  # The tag is usually used mid-paragraph in Markdown. Kramdown must not alter the script.
  def test_script_survives_kramdown_in_a_paragraph
    require "kramdown"
    out = tag("'#0D2B45'")
    script = out[%r{<script>(.*)</script>}m, 1]
    html = Kramdown::Document.new("Some text #{out} more text.").to_html
    built = html[%r{<script>(.*?)</script>}m, 1]
    refute_nil built
    refute_includes built, "&amp;"
    assert_equal script.gsub(/\s+/, ""), built.gsub(/\s+/, "").gsub('"></path>', '"/>')
  end
end
