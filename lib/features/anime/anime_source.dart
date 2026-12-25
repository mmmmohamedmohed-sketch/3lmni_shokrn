import 'dart:convert';

class AnimeSource {
  static const String id = 'egydead_anime';
  static const String host = 'tv10.egydead.live';
  static const String rootDomain = 'egydead.live';
  static const String baseUrl = 'https://$host';
  
  // رابط مسلسلات الأنمي الشغال مباشرة كما طلبت
  static const String animeSeriesUrl =
      '$baseUrl/series-category/anime-series/';

  // 1. سكريبت الكتابة في مربع البحث والضغط على زر البحث الفعلي في الموقع (مثل الصورة 4)
  static String buildSearchScript(String query) {
    final encoded = jsonEncode(query.trim());
    return '''
    (function() {
      var q = $encoded;
      var inp = document.querySelector('input[type="search"], input[name="s"], input[placeholder*="بحث"], form input[type="text"]');
      if (inp) {
        inp.focus();
        inp.value = q;
        inp.dispatchEvent(new Event('input', { bubbles: true }));
        var form = inp.closest('form');
        if (form) {
          var btn = form.querySelector('button, input[type="submit"]');
          if (btn) { btn.click(); return 'CLICKED'; }
          form.submit();
          return 'SUBMITTED';
        }
      }
      window.location.href = '$baseUrl/?s=' + encodeURIComponent(q);
      return 'REDIRECTED';
    })();
    ''';
  }

  // 2. سكريبت استخراج كروت مسلسلات الأنمي (الحلقات والمسلسلات مباشرة)
  static const String extractCardsJs = r'''
  (function() {
    var items = [], seen = new Set();
    var links = document.querySelectorAll('li a, article a, .movieItem a, .BoxItem a');
    links.forEach(function(a) {
      var href = a.href;
      if (!href || seen.has(href)) return;
      if (href.includes('/category/') || href.includes('/series-category/') || href.includes('/tag/') || href.includes('/page/') || href.includes('#')) return;

      var card = a.closest('li, article, .movieItem, .BoxItem') || a.parentElement;
      var img = (card ? card.querySelector('img') : null) || a.querySelector('img');
      if (!img) return;

      var poster = img.getAttribute('data-src') ||
                   img.getAttribute('data-lazy-src') ||
                   img.src || '';
      if (!poster || poster.includes('Logo') || poster.startsWith('data:')) return;

      var titleEl = card ? card.querySelector('h1, h2, h3, .title') : null;
      var rawTitle = (titleEl ? titleEl.innerText : (a.getAttribute('title') || img.alt || a.innerText || '')).trim();
      if (!rawTitle || rawTitle.length < 2) return;

      var cardText = card ? card.innerText : '';
      var y = rawTitle.match(/(20\d{2}|19\d{2})/) || cardText.match(/(20\d{2}|19\d{2})/);
      var epMatch = rawTitle.match(/الحلقة\s*\d+/);
      var quality = epMatch ? epMatch[0] : (rawTitle.includes('مدبلج') ? 'مدبلج' : 'أنمي');

      var cleanTitle = rawTitle
        .replace(/^(مشاهدة\s*)?(فيلم|انمي|مسلسل)\s+/i, '')
        .replace(/(مترجمة|مترجم|كامل|اون\s*لاين|مدبلجة|مدبلج)/gi, '')
        .replace(/\s+/g, ' ')
        .trim();

      if (!cleanTitle || cleanTitle.length < 2) cleanTitle = rawTitle;

      seen.add(href);
      items.push({
        title: cleanTitle,
        poster: poster,
        url: href,
        year: y ? y[0] : '2026',
        quality: quality,
        sourceId: 'egydead_anime'
      });
    });
    return JSON.stringify(items);
  })();
  ''';

  // 3. سكريبت الضغط على زر "المشاهدة والتحميل" الأحمر الكبير (مثل الصورة 5)
  static const String clickWatchButtonJs = r'''
  (function() {
    window.open = function() { return null; };
    var btns = Array.from(document.querySelectorAll('a, button, form button, input[type="submit"], div[class*="watch"], span'));
    var watchBtn = btns.find(function(b) {
      var t = (b.innerText || b.value || '').trim();
      return t.includes('المشاهده والتحميل') || t.includes('المشاهدة والتحميل');
    });
    if (watchBtn) {
      if (watchBtn.href && watchBtn.href.startsWith('http')) {
        return JSON.stringify({ type: 'url', value: watchBtn.href });
      }
      watchBtn.click();
      var parentA = watchBtn.closest('a');
      if (parentA && parentA.href) {
        return JSON.stringify({ type: 'url', value: parentA.href });
      }
      return JSON.stringify({ type: 'clicked', value: '' });
    }
    return JSON.stringify({ type: 'none', value: '' });
  })();
  ''';

  // 4. سكريبت استخراج السيرفرات بعد فتح صفحة المشاهدة
  static const String extractServersJs = r'''
  (function() {
    window.open = function() { return null; };
    var desc = document.querySelector('.story, [class*="story"], .entry-content p');
    var srvs = [], seen = new Set(), idx = 0;

    var serverEls = document.querySelectorAll('ul.serversList li, .servers li, [data-link], [data-url], [data-src], .watchServers li, button[data-embed], li[data-server]');
    serverEls.forEach(function(el) {
      if (el.closest('header, nav, footer')) return;
      var txt = (el.innerText || '').trim().replace(/\s+/g, ' ');
      if (txt.length >= 2 && txt.length <= 40 && !txt.includes('تحميل') && !txt.includes('1XBET')) {
        if (!seen.has(txt)) {
          seen.add(txt);
          el.setAttribute('data-fox-anime-srv', idx);
          srvs.push({ name: txt, index: idx });
          idx++;
        }
      }
    });

    if (srvs.length === 0) {
      srvs.push({ name: 'سيرفر الأنمي المباشر (HD)', index: 0 });
    }

    return JSON.stringify({
      servers: srvs,
      story: desc ? desc.innerText.trim() : 'مشاهدة ممتعة عبر قسم الأنمي في Fox Movie.'
    });
  })();
  ''';

  // 5. سكريبت تشغيل السيرفر وعزل المشغل وإخفاء إعلانات 1XBET نهائياً
  static String isolateJs({int serverIndex = 0}) {
    return '''
    (function() {
      window.open = function() { return null; };
      
      var srvBtn = document.querySelector('[data-fox-anime-srv="$serverIndex"]');
      if (srvBtn) {
        srvBtn.click();
        var link = srvBtn.querySelector('a');
        if (link) link.click();
      }

      setTimeout(function() {
        var playBtn = document.querySelector('.jw-display-icon-container, .vjs-big-play-button, button[aria-label="Play"], [class*="play"]');
        if (playBtn) playBtn.click();
      }, 500);

      setTimeout(function() {
        if (!document.getElementById('fox-anime-isolate')) {
          var s = document.createElement('style');
          s.id = 'fox-anime-isolate';
          s.innerHTML = 'body > *:not(iframe):not(video):not(.jwplayer):not(.video-js) { display: none !important; opacity: 0 !important; pointer-events: none !important; } html, body { background: #000 !important; margin: 0 !important; padding: 0 !important; overflow: hidden !important; } iframe, video, .jwplayer, .video-js { position: fixed !important; top: 0 !important; left: 0 !important; width: 100vw !important; height: 100vh !important; z-index: 2147483647 !important; border: none !important; background: #000 !important; display: block !important; opacity: 1 !important; pointer-events: auto !important; }';
          document.head.appendChild(s);
        }
        var t = document.querySelector('iframe[src*="http"]:not([src*="1xbet"]):not([src*="ads"]), video, .jwplayer, .video-js');
        if (t) {
          document.body.appendChild(t);
          var v = t.tagName === 'VIDEO' ? t : t.querySelector('video');
          if (v) v.play().catch(function(){});
        }
      }, 1000);
    })();
    ''';
  }
}
