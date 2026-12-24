class QfilmSource {
  static const String id = 'qfilm';
  static const String host = 'qfilm.tv';
  static const String baseUrl = 'https://$host';
  static const String moviesUrl = '$baseUrl/movies';

  static const String extractCardsJs = r'''
    (function() {
      var items = [], seen = new Set();
      var badWords = /^(20\d{2}|1080p|720p|480p|360p|300p|HD|WEB-DL|Blu-ray|HDCAM|CAM|TS|مترجم|مدبلج|فيلم|يعرض قريباً|يعرض قريبا|قريباً|جديد)$/i;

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

        var title = '';
        if (card) {
          var h = card.querySelector('h2, h3, h4');
          if (h) title = (h.innerText || '').trim();
        }
        if (!title || badWords.test(title)) {
          title = (img.alt || a.title || '').replace(/مشاهدة|فيلم|مترجم|مدبلج|اون لاين|كامل|بجودة|HD|1080p|720p/gi, '').trim();
        }
        if (!title || badWords.test(title) || title.length < 2) {
          var lines = txt.split('\n').map(s => s.trim()).filter(s => s.length >= 2 && !badWords.test(s) && !/^\d+(\.\d+)?$/.test(s) && !s.includes('•'));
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
  ''';

  static const String extractServersJs = r'''
    (function() {
      window.open = function() { return null; };
      var w = Array.from(document.querySelectorAll('a, button')).find(e =>
        (e.innerText || '').includes('مشاهدة') || (e.href || '').includes('/watch/')
      );
      if (w && w.href && !location.href.includes('/watch/')) {
        return JSON.stringify({ redirect: w.href });
      }

      var srvs = [], seen = new Set(), idx = 0;
      var targetRegex = /^(1080p|720p|480p|360p|300p|UQload|Abyss|Vidmoly|Anafast|VidSpeed|MP4Plus|Vidara|Byse|Vidoba|Dood|Stream|Mixdrop|سيرفر)/i;

      document.querySelectorAll('button, a, li, div[onclick], div[data-src], div[data-url], div[class*="cursor-pointer"]').forEach(function(b) {
        if (b.closest('header, nav, footer')) return;
        var rawText = (b.innerText || '').trim().replace(/\s+/g, ' ');
        if (rawText.includes('WEB-DL') || rawText.includes('HDCAM') || rawText.includes('Blu-ray')) return;
        if (targetRegex.test(rawText) && rawText.length <= 22) {
          if (!seen.has(rawText)) {
            seen.add(rawText);
            b.setAttribute('data-fox-srv', idx);
            srvs.push({ name: rawText, index: idx });
            idx++;
          }
        }
      });

      var d = document.querySelector('p, [class*="story"], [class*="desc"], [class*="synopsis"]');
      return JSON.stringify({
        servers: srvs,
        story: d ? d.innerText.trim() : 'مشاهدة ممتعة بأعلى جودة عبر Fox Movie.'
      });
    })();
  ''';

  static String isolateJs(int serverIndex) {
    return '''
      (function() {
        window.open = function() { return null; };
        var btn = document.querySelector('[data-fox-srv="$serverIndex"]');
        if (btn) btn.click();

        setTimeout(function() {
          if (!document.getElementById('fox-isolate')) {
            var s = document.createElement('style');
            s.id = 'fox-isolate';
            s.innerHTML = 'body > *:not(iframe):not(video) { opacity: 0 !important; pointer-events: none !important; display: none !important; } html, body { background: #000 !important; margin: 0 !important; padding: 0 !important; overflow: hidden !important; } iframe, video { position: fixed !important; top: 0 !important; left: 0 !important; width: 100vw !important; height: 100vh !important; z-index: 2147483647 !important; border: none !important; background: #000 !important; opacity: 1 !important; pointer-events: auto !important; display: block !important; }';
            document.head.appendChild(s);
          }
          var t = document.querySelector('iframe[src*="http"], video');
          if (t) {
            document.body.appendChild(t);
            if (t.tagName === 'VIDEO') t.play().catch(function(){});
          }
        }, 750);
      })();
    ''';
  }
}
