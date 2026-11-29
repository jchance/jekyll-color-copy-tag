# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-11-28

### Added

- Colors can be written as 3, 4, 6 or 8 digit hex, `rgb()`/`rgba()`, `hsl()`/`hsla()` (comma or space syntax) or any CSS named color. Text color is picked from the real RGB value.
- A bare variable such as `{% color_copy page.color %}` is now looked up in the Liquid context. Quoted strings stay literal.
- A visually hidden `role="status"` live region announces "Copied #2BB3B1" (or "Could not copy #2BB3B1").
- Copying falls back to a hidden textarea and `document.execCommand('copy')` when `navigator.clipboard` is missing (plain http, LAN previews).
- `.github/workflows/test.yml` runs the tests on Ruby 3.1, 3.2 and 3.3. A `Rakefile` provides `bundle exec rake`.

### Changed

- Every copy control is now a `<button type="button">` with an accessible name such as "Copy #2BB3B1". Swatches were a `<div>` and could not be focused or used from the keyboard. Class names (`color-copy-btn`, `color-copy-swatch`) are unchanged.
- The inline `onclick="copyToClipboard(...)"` handler is gone. The page gets one delegated click listener, and the global `window.copyToClipboard` is no longer defined.
- Buttons now hold two spans (`color-copy-icon`, `color-copy-label`) and the swatch label is a `color-copy-label` span. Copy feedback swaps those spans instead of replacing the button's contents, so the accessible name stays.
- During the "Copied" state the text color is chosen against `copied_color`, not the original background (white on the default `#2BB3B1` was 2.57:1). Buttons carry a new `data-copied-text` attribute for this.
- The script, a small `<style>` block and the live region are emitted once per rendered page, tracked on the Liquid context instead of by writing a flag into page data. The script is idempotent, so pages that render several excerpts still run it once.
- Copied text is the normalised form of what you wrote: hex is kept as written, `rgb()`/`hsl()` are re-spaced, names are lowercased.
- Translucent colors are composited over white when picking text color.
- Required values are validated and HTML-escaped, including `copied_color`, `swatch_width` and `swatch_height` from `_config.yml`.
- `{% color_copy %}` with no argument raises a `Liquid::SyntaxError` at parse time (it was a `NoMethodError`).

### Fixed

- `#fff`, `#abc` and named colors no longer raise `ArgumentError` and fail the build. `rgb(10,20,30)` is no longer split at its commas. 4 and 8 digit hex keep their alpha.
- Invalid colors (for example `#zzzzzz`) log a warning naming the page and the value and render a disabled "Invalid colour" placeholder.
- A color string could reach an HTML attribute, a `style` attribute and an inline JavaScript string unescaped. Only parsed colors are output now.
- Clicking twice within the feedback timeout no longer leaves the button stuck on "Copied".
- A missing or blocked `navigator.clipboard` no longer throws before the error handler. Failure is shown and announced.
- Two unused `data-copy-icon` / `data-copied-icon` attributes are no longer emitted on every button.
- The script is written without `&` characters, because kramdown escapes `&&` when the tag sits in a paragraph, which breaks the code.
- Tests now run (they called a module as a class and checked a class name the code never emitted).

### Packaging

- The gemspec is now tracked in git (`.gitignore` had a `*.gemspec` rule, so a fresh clone could not run `bundle install`).
- Removed the stale `_includes/color_copy.js`. The script has been inline since 1.0.5.

### Note

- This file has no entries for 1.0.1 to 1.0.4. They predate this changelog and the git history only has their commit subjects (a naming conflict, the entry point and the `liquid` dependency), so no detail is recorded here.

## [1.0.6] - 2026-08-29

### Added

- Added `required_ruby_version >= 3.0` to gemspec

## [1.0.5] - 2026-08-29

### Fixed

- **CRITICAL:** JavaScript is now automatically injected into pages that use the tag. Removed dependency on `{% include color_copy.js %}` which required manual file copying. Users no longer need any setup beyond adding the gem to their Gemfile and `_config.yml`.
- Fixed checkmark SVG icon rendering in copy feedback

## [1.0.0] - 2026-08-29

### Added

- Initial release of jekyll-color-copy-tag
- `{% color_copy '#HEX' %}` Liquid tag for rendering clickable copy buttons
- Button sizing: small, medium (default), large
- Paint swatches with `swatch` modifier and custom dimensions via `swatch_WxH` syntax
- WCAG contrast ratio calculation for automatic black/white text selection
- Copy-to-clipboard feedback: background color change and icon swap
- Configurable copied-to-clipboard feedback color via `_config.yml`
- Configurable default swatch dimensions in `_config.yml`
- Embedded Bootstrap Icons (copy icon, check-lg icon)
- No external dependencies (FontAwesome, etc.)
- Full accessibility support with title attributes
