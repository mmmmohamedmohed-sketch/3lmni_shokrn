import 'dart:convert';

class QfilmJs {
  static String buildSearchScript(String query) {
    final encoded = jsonEncode(query);
    return """
      (function() {
        var q = $encoded;
        var openBtns = Array.from(document.querySelectorAll('button, a, [role="button"]')).filter(function(el) {
          var h = (el.innerHTML || '').toLowerCase();
          var t = (el.innerText || el.getAttribute('aria-label') || '').toLowerCase();
          return h.includes('search') || h.includes('magnifying') || t.includes('بحث') || t.includes('search');
        });
        if (openBtns.length > 0) openBtns[0].click();

        setTimeout(function() {
          var inputs = Array.from(document.querySelectorAll('input[type="search"], input[type="text"], input:not([type])')).filter(function(i) {
            return i.offsetParent !== null || i.placeholder;
          });
          if (inputs.length > 0) {
            var inp = inputs[0];
            inp.focus();
            var nativeSetter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value').set;
            if (nativeSetter) {
              nativeSetter.call(inp, q);
            } else {
              inp.value = q;
            }
            inp.dispatchEvent(new Event('input', { bubbles: true }));
            inp.dispatchEvent(new Event('change', { bubbles: true }));
            inp.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true }));
            inp.dispatchEvent(new KeyboardEvent('keyup', { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true }));
            if (inp.form) {
              try { inp.form.submit(); } catch(e) {}
            }
          }
        }, 350);
      })();
    """;
  }

  static const String parseCards = r"""
    (function() {
      var items = [], seen = new Set();
      var badWords = /^(20\d{2}|1080p|720p|480p|360p|HD|WEB-DL|BluRay|HDCAM|CAM|TS|مترجم|مدبلج|جديد|فيلم|يعرض قريبا|يعرض قريباً)$/i;

      document.querySelectorAll('a[href*="/movie/"], a[href*="/watch/"]').forEach(function(a) {
        var href = a.href;
        if (!href || seen.has(href)) return;
        var card = a.closest('article, div[class*="card"], div[class*="item"], div[class*="movie"], div[class*="post"]') || a.parentElement;
        var img = (card ? card.querySelector('img') : null) || a.querySelector('img');
        if (!img) return;
        var poster = img.getAttribute('data-src') || img.getAttribute('data-lazy-src') || img.src || '';
        if (!poster || poster.startsWith('data:')) return;

        var txt = card ? card.innerText : '';
        var y = txt.match(/(20\d{2})/);
        var q = txt.match(/(1080p|720p|480p|360p|WEB-DL|BluRay|HDCAM|HD)/i);

        var title = '';
        if (card) {
          var h = card.querySelector('h2, h3, h4');
          if (h) title = (h.innerText || '').trim();
        }
        if (!title || badWords.test(title)) {
          title = (img.alt || a.title || '').replace(/مشاهدة|فيلم|مترجم|مدبلج|اون لاين|كامل|بجودة|HD|1080p|720p/gi, '').trim();
        }
        if (!title || badWords.test(title) || title.length < 2) {
          var lines = txt.split('\n').map(s => s.trim()).filter(s => s.length >= 2 && !badWords.test(s) && !/^\d+(\.\d+)?$/.test(s));
          if (lines.length > 0) title = lines[0];
        }
        if (!title || title.length < 2) return;

        seen.add(href);
        items.push({
          title: title.split('\n')[0].trim(),
          poster: poster,
          url: href,
          year: y ? y[0] : '2026',
          quality: q ? q[0].toUpperCase() : 'HD',
          sourceId: 'qfilm'
        });
      });
      return JSON.stringify(items);
    })();
  """;

  static const String parseServers = r"""
    (function() {
      window.open = function() { return null; };
      var w = Array.from(document.querySelectorAll('a, button')).find(e =>
        (e.innerText || '').includes('مشاهدة') && (e.href || '').includes('/watch/')
      );
      if (w && w.href && !location.href.includes('/watch/')) {
        return JSON.stringify({ redirect: w.href });
      }

      var srvs = [], seen = new Set(), idx = 0;
      var targetRegex = /^(1080p|720p|480p|360p|UQload|Abyss|Vidmoly|Anafast|VidSpeed|MP4Plus|Vidara|Byse|Vidoba|Dood|Stream|Mixdrop|سيرفر\s*\d+)/i;

      document.querySelectorAll('button, a, li, div[onclick], div[data-src], div[data-url], div[class*="cursor-pointer"]').forEach(function(el) {
        if (el.closest('header, nav, footer')) return;
        var rawText = (el.innerText || '').trim().replace(/\s+/g, ' ');
        if (rawText.includes('WEB-DL') || rawText.includes('HDCAM') || rawText.includes('Blu-ray')) return;

        if (targetRegex.test(rawText) && rawText.length <= 22) {
          if (!seen.has(rawText)) {
            seen.add(rawText);
            el.setAttribute('data-fox-srv', idx);
            srvs.push({ name: rawText, index: idx });
            idx++;
          }
        }
      });

      var d = document.querySelector('p, [class*="story"], [class*="desc"], [class*="synopsis"]');
      return JSON.stringify({
        servers: srvs,
        story: d ? d.innerText.trim() : 'مشاهدة ممتعة بأعلى جودة عبر تطبيق Fox Movie.'
      });
    })();
  """;

  static String buildIsolateScript(int serverIndex) {
    return """
      (function() {
        window.open = function() { return null; };
        var btn = document.querySelector('[data-fox-srv="$serverIndex"]');
        if (btn) btn.click();

        setTimeout(function() {
          if (!document.getElementById('fox-isolate')) {
            var s = document.createElement('style');
            s.id = 'fox-isolate';
            s.innerHTML = 'body > *:not(iframe):not(video) { opacity: 0 !important; pointer-events: none !important; } html, body { background: #000 !important; margin: 0 !important; padding: 0 !important; overflow: hidden !important; } iframe, video { position: fixed !important; top: 0 !important; left: 0 !important; width: 100vw !important; height: 100vh !important; z-index: 2147483647 !important; border: none !important; background: #000 !important; opacity: 1 !important; pointer-events: auto !important; }';
            document.head.appendChild(s);
          }
          var t = document.querySelector('iframe[src*="http"], video');
          if (t) {
            document.body.appendChild(t);
            if (t.tagName === 'VIDEO') t.play().catch(function(){});
          }
        }, 750);
      })();
    """;
  }
}
