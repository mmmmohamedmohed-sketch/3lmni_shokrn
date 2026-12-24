class MycimaSource {
  static const String id = 'mycima';
  static const String host = 'mycima.cc';
  static const String baseUrl = 'https://www.$host';
  static const String moviesUrl = '$baseUrl/categories-cimawbas.php?cat=cimawbas-movies-online';

  static const String extractCardsJs = r'''
    (function() {
      var items = [], seen = new Set();
      document.querySelectorAll('a[href*="watch.php"]').forEach(function(a) {
        var href = a.href;
        if (!href || seen.has(href)) return;

        var card = a.closest('li, article, div') || a.parentElement;
        var img = (card ? card.querySelector('img') : null) || a.querySelector('img');
        if (!img) return;
        var poster = img.getAttribute('data-src') || img.getAttribute('data-lazy-src') || img.src || '';
        if (!poster || poster.includes('melody-lzld.png') || poster.startsWith('data:')) return;

        var titleEl = card ? card.querySelector('h3, h2, h4, .title') : null;
        var rawTitle = (titleEl ? titleEl.innerText : (a.title || img.alt || '')).trim();
        if (!rawTitle || rawTitle.length < 3) return;

        var y = rawTitle.match(/20\d{2}/);
        var cleanTitle = rawTitle
          .replace(/^(مشاهدة\s+)?فيلم\s+/i, '')
          .replace(/(20\d{2}|كامل|مترجم|مدبلج|يوتيوب|Full HD|WEB-DL|HD)/gi, '')
          .replace(/\s+/g, ' ')
          .trim();

        if (!cleanTitle || cleanTitle.length < 2) cleanTitle = rawTitle;
        seen.add(href);
        items.push({
          title: cleanTitle,
          poster: poster,
          url: href,
          year: y ? y[0] : '2026',
          quality: 'HD',
          sourceId: 'mycima'
        });
      });
      return JSON.stringify(items);
    })();
  ''';

  static const String extractServersJs = r'''
    (function() {
      window.open = function() { return null; };
      var desc = document.querySelector('p, [class*="desc"], [class*="story"]');
      return JSON.stringify({
        servers: [
          { name: 'سيرفر المشاهدة المباشر (HD)', index: 0 }
        ],
        story: desc ? desc.innerText.trim() : 'مشاهدة ممتعة عبر تطبيق Fox Movie.'
      });
    })();
  ''';

  static String isolateJs() {
    return '''
      (function() {
        window.open = function() { return null; };
        var playBtn = document.querySelector('.jw-display-icon-container, .vjs-big-play-button, button[aria-label*="Play"], [class*="play"]');
        if (playBtn) playBtn.click();

        setTimeout(function() {
          if (!document.getElementById('fox-mycima-isolate')) {
            var s = document.createElement('style');
            s.id = 'fox-mycima-isolate';
            s.innerHTML = 'body > *:not(iframe):not(video):not(.jwplayer):not(.video-js) { display: none !important; opacity: 0 !important; pointer-events: none !important; } html, body { background: #000 !important; margin: 0 !important; padding: 0 !important; overflow: hidden !important; } iframe, video, .jwplayer, .video-js { position: fixed !important; top: 0 !important; left: 0 !important; width: 100vw !important; height: 100vh !important; z-index: 2147483647 !important; border: none !important; background: #000 !important; display: block !important; opacity: 1 !important; pointer-events: auto !important; }';
            document.head.appendChild(s);
          }
          var t = document.querySelector('iframe[src*="http"], video, .jwplayer, .video-js');
          if (t) {
            document.body.appendChild(t);
            var v = t.tagName === 'VIDEO' ? t : t.querySelector('video');
            if (v) v.play().catch(function(){});
          }
        }, 800);
      })();
    ''';
  }
}
