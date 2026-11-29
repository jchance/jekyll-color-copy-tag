require_relative "test_helper"

class ColorParserTest < Minitest::Test
  P = Jekyll::ColorCopyTag::ColorParser

  def rgb(str)
    c = P.parse(str)
    c && [c.r.round, c.g.round, c.b.round, c.a.round(3)]
  end

  def test_hex_lengths
    assert_equal [255, 255, 255, 1.0], rgb("#fff")
    assert_equal [170, 187, 204, 1.0], rgb("#abc")
    assert_equal [170, 187, 204, 0.867], rgb("#abcd")
  end

  def test_hex_6_and_8
    assert_equal [43, 179, 177, 1.0], rgb("#2BB3B1")
    assert_equal [0, 0, 0, 0.502], rgb("#00000080")
  end

  def test_invalid_hex
    ["#", "#ff", "#fffff", "#fffffff", "#zzzzzz", "fff", "# fff", "#ggg"].each { |s| assert_nil P.parse(s), s }
  end

  def test_rgb_forms
    assert_equal [10, 20, 30, 1.0], rgb("rgb(10,20,30)")
    assert_equal [10, 20, 30, 1.0], rgb("rgb(10 20 30)")
    assert_equal [10, 20, 30, 0.5], rgb("rgba(10, 20, 30, 0.5)")
    assert_equal [10, 20, 30, 0.5], rgb("rgb(10 20 30 / 50%)")
    assert_equal [128, 255, 0, 1.0], rgb("rgb(50%, 100%, 0%)")
    assert_equal [255, 0, 0, 1.0], rgb("rgb(300, -5, 0)") # clamped
  end

  def test_hsl_forms
    assert_equal [255, 0, 0, 1.0], rgb("hsl(0, 100%, 50%)")
    assert_equal [0, 255, 0, 1.0], rgb("hsl(120 100% 50%)")
    assert_equal [0, 0, 255, 0.5], rgb("hsla(240deg, 100%, 50%, 0.5)")
    assert_equal [255, 0, 0, 1.0], rgb("hsl(360, 100%, 50%)")
    assert_equal [128, 128, 128, 1.0], rgb("hsl(10, 0%, 50%)")
  end

  def test_malformed_functions
    ["rgb()", "rgb(1,2)", "rgb(1,2,3,4,5)", "rgb(1 2, 3)", "rgb(1 2 3 / 4 / 5)", "hsl(1, 2, 3)",
     "rgb(a,b,c)", "rgb(1,2,3", "foo(1,2,3)", "rgb(1,2,3);alert(1)", "rgb(1,2,3)x"].each do |s|
      assert_nil P.parse(s), s
    end
  end

  def test_named_colors
    assert_equal 148, P::NAMED.size
    assert_equal [255, 0, 0, 1.0], rgb("red")
    assert_equal [102, 51, 153, 1.0], rgb("rebeccapurple")
    assert_equal [128, 128, 128, 1.0], rgb("Grey")
    assert_nil P.parse("transparentish")
    assert_equal "red", P.parse("RED").css
  end

  def test_normalised_css
    assert_equal "rgb(10, 20, 30)", P.parse(" RGB( 10,20 ,30 ) ").css
    assert_equal "rgb(10 20 30 / 0.5)", P.parse("rgb(10   20 30/0.5)").css
    assert_equal "#2BB3B1", P.parse(" #2BB3B1 ").css
  end

  def test_contrast_text
    assert_equal "#000", P.text_color(P.parse("#fff"))
    assert_equal "white", P.text_color(P.parse("#000"))
    # Mid-grey is the worst case for black-or-white text: about 4.6:1.
    ratio = P.contrast_ratio(P.parse("#767676"), P.parse("#ffffff"))
    assert_in_delta 4.54, ratio, 0.01
    worst = (0..255).map { |v| P.best_contrast(P::Color.new("x", v, v, v, 1.0)) }.min
    assert_operator worst, :>=, 4.5
    assert_operator worst, :<, 7
  end

  def test_alpha_is_composited_over_white
    assert_equal "#000", P.text_color(P.parse("rgba(0,0,0,0.1)"))
  end
end
