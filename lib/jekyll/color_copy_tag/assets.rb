module Jekyll
  module ColorCopyTag
    # The page-level pieces the buttons need: a visually hidden live region,
    # its CSS, and one delegated click handler. Emitted once per rendered page.
    # The script avoids "&" because kramdown escapes it when the tag sits inside
    # a paragraph, which would break the code.
    module Assets
      STYLE = <<~CSS.freeze
        .color-copy-status{position:absolute;width:1px;height:1px;margin:-1px;padding:0;border:0;overflow:hidden;clip:rect(0,0,0,0);clip-path:inset(50%);white-space:nowrap}
      CSS

      SCRIPT = <<~'JS'.freeze
        (function () {
          if (window.__colorCopyReady) return;
          window.__colorCopyReady = true;
          var FEEDBACK_MS = 1200;
          var CHECK = '<svg xmlns="http://www.w3.org/2000/svg" aria-hidden="true" focusable="false" viewBox="0 0 16 16" width="1em" height="1em" style="vertical-align: -0.125em; fill: currentColor;"><path d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.75.75 0 0 1 1.06-1.06L6 11.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/></svg>';

          function announce(message) {
            var region = document.querySelector('[data-color-copy-status]');
            if (!region) return;
            region.textContent = '';
            window.setTimeout(function () { region.textContent = message; }, 50);
          }

          function legacyCopy(text) {
            var previous = document.activeElement;
            var area = document.createElement('textarea');
            var ok = false;
            area.value = text;
            area.setAttribute('readonly', '');
            area.setAttribute('aria-hidden', 'true');
            area.style.cssText = 'position:fixed;top:0;left:0;width:1px;height:1px;opacity:0;pointer-events:none;';
            document.body.appendChild(area);
            try {
              area.select();
              area.setSelectionRange(0, text.length);
              ok = document.execCommand('copy');
            } catch (e) {
              ok = false;
            }
            document.body.removeChild(area);
            if (previous) { if (previous.focus) previous.focus(); }
            return ok;
          }

          function copyText(text) {
            var clip = window.navigator ? window.navigator.clipboard : null;
            var canAsync = clip ? typeof clip.writeText === 'function' : false;
            if (canAsync ? window.isSecureContext !== false : false) {
              try {
                return clip.writeText(text).catch(function () {
                  if (!legacyCopy(text)) throw new Error('Copy failed');
                });
              } catch (e) {
                /* fall through to the legacy path */
              }
            }
            return new Promise(function (resolve, reject) {
              if (legacyCopy(text)) { resolve(); } else { reject(new Error('Copy failed')); }
            });
          }

          // Puts back exactly what was on the button before any feedback.
          function restore(button) {
            var saved = button.__colorCopySaved;
            if (!saved) return;
            var icon = button.querySelector('.color-copy-icon');
            var label = button.querySelector('.color-copy-label');
            window.clearTimeout(button.__colorCopyTimer);
            if (saved.style === null) { button.removeAttribute('style'); } else { button.setAttribute('style', saved.style); }
            if (icon) { if (saved.iconHTML !== null) icon.innerHTML = saved.iconHTML; }
            if (label) {
              label.innerHTML = saved.labelHTML;
              if (saved.labelStyle === null) { label.removeAttribute('style'); } else { label.setAttribute('style', saved.labelStyle); }
            }
            button.__colorCopySaved = null;
          }

          function showFeedback(button, ok) {
            var icon = button.querySelector('.color-copy-icon');
            var label = button.querySelector('.color-copy-label');
            // A second click inside the timeout puts the real original back first,
            // so the snapshot below is never the "Copied" state.
            restore(button);
            button.__colorCopySaved = {
              style: button.getAttribute('style'),
              iconHTML: icon ? icon.innerHTML : null,
              labelHTML: label ? label.innerHTML : '',
              labelStyle: label ? label.getAttribute('style') : null
            };
            if (ok) {
              var bg = button.getAttribute('data-copied-color');
              var fg = button.getAttribute('data-copied-text');
              if (bg) button.style.background = bg;
              if (fg) {
                button.style.color = fg;
                if (label) label.style.color = fg;
              }
              if (icon) {
                icon.innerHTML = CHECK;
                if (label) label.textContent = 'Copied';
              } else if (label) {
                label.innerHTML = CHECK;
              }
            } else if (label) {
              label.textContent = 'Copy failed';
            }
            button.__colorCopyTimer = window.setTimeout(function () { restore(button); }, FEEDBACK_MS);
          }

          document.addEventListener('click', function (event) {
            var target = event.target;
            var button = target ? (target.closest ? target.closest('[data-color-copy-button]') : null) : null;
            if (!button) return;
            if (button.disabled) return;
            var text = button.getAttribute('data-color');
            if (!text) return;
            copyText(text).then(function () {
              showFeedback(button, true);
              announce('Copied ' + text);
            }, function () {
              showFeedback(button, false);
              announce('Could not copy ' + text);
            });
          });
        })();
      JS

      REGION = '<span class="color-copy-status" role="status" aria-live="polite" data-color-copy-status></span>'.freeze

      def self.html
        "<style>\n#{STYLE}</style>\n#{REGION}\n<script>\n#{SCRIPT}</script>".gsub(/\n[ \t]*\n/, "\n")
      end
    end
  end
end
