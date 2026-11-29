# jekyll-color-copy-tag

A Jekyll Liquid tag that renders a button or a paint swatch for a color. Click it (or press Enter or Space) and the color goes to the clipboard. The tag picks black or white label text, whichever has the higher contrast against the color.

- No dependencies. It carries its own SVG icons.
- Accepts hex (3, 4, 6 or 8 digits), `rgb()`/`rgba()`, `hsl()`/`hsla()` and CSS color names.
- Three button sizes, plus swatches with configurable dimensions.
- Real `<button>` elements, with a screen reader announcement when the copy works or fails.
- Copies on plain http pages too, using a fallback when the Clipboard API isn't available.

## Installation

Add the gem to your `Gemfile`:

```ruby
gem "jekyll-color-copy-tag"
```

Enable it in `_config.yml`:

```yaml
plugins:
  - jekyll-color-copy-tag
```

The script and its few lines of CSS are added to any page that uses the tag. You don't include anything yourself.

## Usage

### Copy buttons

```liquid
{% color_copy '#2BB3B1' %}        {# medium (default) #}
{% color_copy '#2BB3B1', sm %}    {# small #}
{% color_copy '#2BB3B1', lg %}    {# large #}
```

### Paint swatches

```liquid
{% color_copy '#2BB3B1', swatch %}              {# uses config dimensions, 100x100 by default #}
{% color_copy '#2BB3B1', swatch_150x150 %}      {# 150x150 #}
{% color_copy '#2BB3B1', swatch_200x100 %}      {# width x height #}
```

The swatch is a button too. Its hex label sits in the corner on a semi-transparent chip.

### Color formats

```liquid
{% color_copy '#fff' %}
{% color_copy '#2BB3B180' %}
{% color_copy 'rgb(10, 20, 30)' %}
{% color_copy 'rgb(10 20 30 / 50%)' %}
{% color_copy 'hsl(174, 62%, 44%)' %}
{% color_copy 'rebeccapurple' %}
```

The copied text is what you wrote, tidied: hex stays as written, `rgb()` and `hsl()` get consistent spacing, and names are lowercased. Commas inside parentheses are fine, so `{% color_copy 'rgb(10,20,30)', sm %}` works.

Translucent colors (4 or 8 digit hex, or an alpha value) are treated as if they sit on a white page when the text color is chosen.

### Variables

An unquoted value that isn't a color is looked up in the Liquid context:

```liquid
{% color_copy page.brand_color %}
{% color_copy page.brand_color, swatch %}
```

A quoted value is always taken literally. If a bare word is a valid color name (`red`), it's treated as the color.

### Invalid colors

A color that can't be parsed doesn't fail the build. The tag logs a warning with the page and the value, like `color_copy: about.md: invalid colour "#zzzzzz"; rendering a placeholder`, and renders a grey, disabled "Invalid colour" button. A tag with no color at all (`{% color_copy %}`) is a Liquid syntax error.

## Configuration

All keys are optional:

```yaml
color_copy:
  copied_color: "#2BB3B1"
  swatch_width: 100
  swatch_height: 100
```

- `copied_color` is the background shown right after a successful copy. It takes any format the tag accepts and defaults to `#2BB3B1`.
- `swatch_width` and `swatch_height` are the default swatch size in pixels, whole numbers from 1 to 2000. Bad values log a warning and fall back to 100.

Override the size per tag with `swatch_WxH`.

## How it works

### Contrast

The tag computes the WCAG relative luminance of the color, works out the contrast ratio against black and against white, and uses whichever is higher. This gives at least 4.5:1, which meets WCAG AA for normal text, on every color. It doesn't reach AAA (7:1) everywhere. Mid-greys around `#767676` are the worst case, at about 4.6:1.

The text color for the "Copied" state is chosen the same way against `copied_color`.

### Copying

One click listener on the document handles every button. When you click:

1. The color is copied with `navigator.clipboard.writeText`. If that isn't available (plain http, some embedded browsers) or it fails, the script copies through a hidden textarea and `document.execCommand('copy')`.
2. The button shows a check mark, and the label changes to "Copied" on buttons. The swatch shows only the check mark.
3. A visually hidden `role="status"` region announces "Copied #2BB3B1". If both copy methods fail, the button reads "Copy failed" and the region says "Could not copy #2BB3B1".
4. After 1.2 seconds the original look comes back. Clicking again before then restarts the timer and still restores the original.

## Accessibility

- Every control is a `<button type="button">` with the accessible name "Copy #2BB3B1", so it can be focused and used from the keyboard. The browser's default focus ring is left alone.
- Label text has at least 4.5:1 contrast (see above), including in the "Copied" state.
- Copy results are announced through a live region.
- Without JavaScript the buttons render but can't copy.

## Styling

Class names: `color-copy-btn`, `color-copy-btn--sm|md|lg`, `color-copy-btn--invalid`, `color-copy-swatch`, `color-copy-icon`, `color-copy-label`. Colors and sizes are set inline, so use `!important` to override them from a stylesheet.

## Upgrading from 1.0.x

- The inline `onclick` and the global `window.copyToClipboard` function are gone. If your own code called `copyToClipboard`, it needs another route.
- Swatches are `<button>` elements instead of `<div>` elements. Check any CSS that targets `div.color-copy-swatch`.
- Buttons now contain `<span class="color-copy-icon">` and `<span class="color-copy-label">`.

## License

MIT License

## Credits

Icons from [Bootstrap Icons](https://icons.getbootstrap.com/) (MIT License)
