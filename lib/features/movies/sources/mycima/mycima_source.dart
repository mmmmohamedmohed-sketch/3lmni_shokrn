import 'dart:convert';

class MycimaSource {
  static const String id = 'mycima';
  static const String host = 'www.mycima.cc';
  static const String rootDomain = 'mycima.cc';
  static const String baseUrl = 'https://$host';
  static const String moviesUrl =
      '$baseUrl/categories-cimawbas.php?cat=cimawbas-movies-online';

  static String buildSearchScript(String query) {
    final encoded = jsonEncode(query);
    return '''
    (function() {
      var q = $encoded;
      var inputs = Array.from(document.querySelectorAll('input[type="search"], input[type="text"], input[name*="s"], input[name*="q"], input[name*="search"], input[placeholder*="بحث"]'));
      var inp = inputs.find(i => i.offsetParent !== null) || inputs[0];
      if (inp) {
        inp.focus();
        inp.value = q;
        inp.dispatchEvent(new Event('input', { bubbles: true }));
        inp.dispatchEvent(new Event('change', { bubbles: true }));
        var form = inp.closest('form');
        if (form) {
          form.submit();
          return 'SUBMITTED';
        }
        var btn = document.querySelector('button[type="submit"], input[type="submit"], .search-btn, button[class*="search"]');
        if (btn) {
          btn.click();
          return 'CLICKED';
        }
        inp.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', keyCode: 13, bubbles: true }));
        return 'ENTER';
      }
      return 'NO_INPUT';
    })();
    ''';
  }

  static const String extractCardsJs = r'''
  (function() {
    var items = [], seen = new Set();
    var links = document.querySelectorAll('a[href*="watch.php"], a[href*="view.php"], .GridItem a, .Thumb--GridItem a, article a');
    links.forEach(function(a) {
      var href = a.href;
      if (!href || seen.has(href)) return;
      if (href.includes('categories-') || href.includes('page=') || href.includes('login') || href.includes('#')) return;

      var card = a.closest('li, article, .GridItem, .Thumb--GridItem, div[class*="video"], div[class*="thumb"], div[class*="item"]') || a.parentElement;
      var img = (card ? card.querySelector('img') : null) || a.querySelector('img');
      if (!img) return;

      var poster = img.getAttribute('data-src') ||
                   img.getAttribute('data-lazy-src') ||
                   img.getAttribute('data-original') ||
                   img.src || '';
      if (!poster || poster.includes('melody-izld.png') || poster.startsWith('data:')) return;

      var titleEl = card ? card.querySelector('h3, h2, h4, .title, [class*="title"], a[title]') : null;
      var rawTitle = (titleEl ? (titleEl.getAttribute('title') || titleEl.innerText) : (a.getAttribute('title') || img.alt || a.innerText || '')).trim();
      if (!rawTitle || rawTitle.length < 2) return;

      var cardText = card ? card.innerText : '';
      var y = rawTitle.match(/(20\d{2}|19\d{2})/) || cardText.match(/(20\d{2}|19\d{2})/);
      var qMatch = (rawTitle + ' ' + cardText).match(/(1080p|720p|480p|360p|WEB-DL|BluRay|HDCAM|CAMRip|HD)/i);
      var quality = qMatch ? qMatch[0].toUpperCase() : (rawTitle.includes('مدبلج') ? 'مدبلج' : 'HD');

      var cleanTitle = rawTitle
        .replace(/^(مشاهدة\s*)?(فيلم|مسلسل)\s+/i, '')
        .replace(/((20\d{2}|19\d{2})|مترجم|كامل|اون\s*لاين|مدبلج|يوتيوب|Full\s*HD|HD|WEB-DL|HDCAM|CAMRip)/gi, '')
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
        sourceId: 'mycima'
      });
    });
    return JSON.stringify(items);
  })();
  ''';

  // فحص هل الصفحة الحالية هي صفحة تفاصيل (view.php) وتحتاج للانتقال لصفحة المشاهدة (watch.php)
  static const String findWatchUrlJs = r'''
  (function() {
    if (window.location.href.includes('watch.php')) return '';
    var watchLink = document.querySelector('a[href*="watch.php"]');
    return watchLink ? watchLink.href : '';
  })();
  ''';

  static const String extractServersJs = r'''
  (function() {
    window.open = function() { return null; };
    var desc = document.querySelector('p, [class*="desc"], [class*="story"], [itemprop="description"]');
    var srvs = [], seen = new Set(), idx = 0;

    var serverEls = document.querySelectorAll('button[data-url], li[data-src], li[data-url], [class*="server"] a, [class*="server"] li, [class*="server"] button, .WatchServersList li, ul.servers li');
    serverEls.forEach(function(el) {
      if (el.closest('header, nav, footer')) return;
      var txt = (el.innerText || '').trim().replace(/\s+/g, ' ');
      if (txt.length >= 2 && txt.length <= 35 && /(سيرفر|مشاهدة|server|1080|720|480|360|جودة|ماي|وي|سريع)/i.test(txt)) {
        if (!seen.has(txt)) {
          seen.add(txt);
          el.setAttribute('data-fox-mycima-srv', idx);
          srvs.push({ name: txt, index: idx });
          idx++;
        }
      }
    });

    if (srvs.length === 0) {
      srvs.push({ name: 'سيرفر المشاهدة المباشر (HD)', index: 0 });
    }

    return JSON.stringify({
      servers: srvs,
      story: desc ? desc.innerText.trim() : 'مشاهدة ممتعة عبر تطبيق Fox Movie.'
    });
  })();
  ''';

  static String isolateJs({int serverIndex = 0}) {
    return '''
    (function() {
      window.open = function() { return null; };
      
      var srvBtn = document.querySelector('[data-fox-mycima-srv="$serverIndex"]');
      if (srvBtn) {
        srvBtn.click();
        var linkInside = srvBtn.querySelector('a');
        if (linkInside) linkInside.click();
      }

      setTimeout(function() {
        var playBtn = document.querySelector('.jw-display-icon-container, .vjs-big-play-button, button[aria-label="Play"], [class*="play"]');
        if (playBtn) playBtn.click();
      }, 450);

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
      }, 950);
    })();
    ''';
  }
}
