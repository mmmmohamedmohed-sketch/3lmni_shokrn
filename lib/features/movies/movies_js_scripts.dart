class MoviesJsScripts {
  static const String extractCards = r'''
    (function() {
      var items = [];
      var seen = new Set();
      var ig = /^(20\d{2}|1080p|720p|480p|360p|300p|HD|WEB-DL|Blu-ray|HDCAM|CAM|TS|مترجم|مدبلج|فيلم|يعرض قريباً|يعرض قريبا|قريباً)$/i;

      document.querySelectorAll('a[href*="/movie/"], a[href*="/watch/"]').forEach(function(a) {
        var href = a.href;
        if (!href || seen.has(href)) return;

        var card = a.closest('article, div[class*="card"], div[class*="item"], div[class*="movie"], div[class*="post"]') || a.parentElement;
        var img = (card ? card.querySelector('img') : null) || a.querySelector('img');
        if (!img) return;

        var poster = img.getAttribute('data-src') || img.getAttribute('data-lazy-src') || img.src || '';
        if (!poster || poster.startsWith('data:')) return;

        var txt = card ? card.innerText : '';
        var y = txt.match(/20\d{2}/);
        var q = txt.match(/(1080p|720p|480p|WEB-DL|Blu-ray|HDCAM|HD)/i);

        // الأولوية للنص الحقيقي داخل البطاقة تماماً كما في النسخة الناجحة مع استبعاد الشارات
        var title = '';
        var els = card ? Array.from(card.querySelectorAll('h1, h2, h3, h4, p, div, span')) : [];
        for (var el of els) {
          if (el.children.length === 0) {
            var t = (el.innerText || '').trim();
            if (t.length >= 2 && !ig.test(t) && !/^\d+(\.\d+)?$/.test(t) && !t.includes(':')) {
              title = t;
              break;
            }
          }
        }
        if (!title || ig.test(title)) {
          title = (img.alt || a.title || '').replace(/مشاهدة|فيلم|مترجم|اون لاين|كامل|بجودة/g, '').trim();
        }
        if (!title || title.length < 2) return;

        seen.add(href);
        items.push({
          title: title.split('\n')[0].trim(),
          poster: poster,
          url: href,
          year: y ? y[0] : '2026',
          quality: q ? q[0].toUpperCase() : 'HD'
        });
      });
      return JSON.stringify(items);
    })();
  ''';

  static const String extractDetailsAndServers = r'''
    (function() {
      window.open = () => null;
      var w = Array.from(document.querySelectorAll('a, button')).find(e =>
        (e.innerText || '').includes('مشاهدة') || (e.href || '').includes('/watch/')
      );
      if (w && w.href && !location.href.includes('/watch/')) {
        return JSON.stringify({ redirect: w.href });
      }

      var srvs = [];
      var seenNames = new Set();
      var idx = 0;

      document.querySelectorAll('button, li[onclick], li[data-src], li[data-url], a[data-src], a[data-url], div[data-src], div[data-url], ul li').forEach(function(b) {
        if (b.closest('header, nav, footer')) return;
        var t = (b.innerText || '').trim().replace(/\n/g, ' ');
        if (/^(1080p|720p|480p|360p|300p|UQload|Abyss|Vidmoly|Anafast|VidSpeed|MP4Plus|Vidara|Byse|Vidoba|Dood|Stream|Mixdrop|سيرفر)/i.test(t) && t.length < 22) {
          if (!seenNames.has(t)) {
            seenNames.add(t);
            b.setAttribute('data-fox-srv', idx);
            srvs.push({ name: t, index: idx });
            idx++;
          }
        }
      });

      var d = document.querySelector('p, [class*="story"], [class*="desc"], [class*="synopsis"]');
      return JSON.stringify({
        servers: srvs,
        story: d ? d.innerText.trim() : 'مشاهدة ممتعة عبر تطبيق Fox Movie.'
      });
    })();
  ''';

  static String isolatePlayerScript(int serverIndex) {
    return '''
      (function() {
        window.open = function() { return null; };
        if (!document.getElementById('fox-isolate')) {
          var s = document.createElement('style');
          s.id = 'fox-isolate';
          s.innerHTML = 'html, body { background: #000 !important; margin: 0 !important; padding: 0 !important; overflow: hidden !important; } body > *:not(iframe):not(video) { display: none !important; opacity: 0 !important; visibility: hidden !important; } iframe, video { position: fixed !important; top: 0 !important; left: 0 !important; width: 100vw !important; height: 100vh !important; z-index: 2147483647 !important; border: none !important; background: #000 !important; display: block !important; opacity: 1 !important; visibility: visible !important; }';
          document.head.appendChild(s);
        }
        var btn = document.querySelector('[data-fox-srv="$serverIndex"]');
        if (btn) btn.click();

        var t = document.querySelector('iframe[src*="http"], video');
        if (t) {
          document.body.appendChild(t);
          if (t.tagName === 'VIDEO') t.play().catch(function(){});
          return 'isolated';
        }
        return 'waiting';
      })();
    ''';
  }
}
