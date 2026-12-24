class ElifSource {
  static const String id = 'elif';
  static const String host = 'w.elif.news';
  static const String baseUrl = 'https://$host';
  static const String moviesUrl = '$baseUrl/category.php?cat=movies3';

  static const String extractCardsJs = r'''
    (function() {
      var items = [], seen = new Set();
      // التقاط روابط الأفلام الحقيقية فقط في موقع اليف فيديو واستبعاد روابط القوائم والأقسام
      document.querySelectorAll('a[href*="watch.php"], a[href*="video.php"], a[href*="vid="]').forEach(function(a) {
        var href = a.href;
        if (!href || seen.has(href)) return;

        var card = a.closest('li, article, div[class*="video"], div[class*="item"], div[class*="col"]') || a.parentElement;
        var img = (card ? card.querySelector('img[src*="uploads"]') : null) || a.querySelector('img');
        if (!img) return;
        var poster = img.getAttribute('data-src') || img.src || '';
        if (!poster) return;

        var h3 = card ? card.querySelector('h3, h2, h4, .title') : null;
        var rawTitle = (h3 ? h3.innerText : (a.title || img.alt || '')).trim();
        if (!rawTitle || rawTitle.length < 3) return;

        var y = rawTitle.match(/20\d{2}/);
        var q = rawTitle.match(/(1080p|720p|480p|Full HD|WEB-DL|HD)/i);
        var cleanTitle = rawTitle
          .replace(/^فيلم\s+/i, '')
          .replace(/(20\d{2}|كامل|مترجم|مدبلج|Full HD|WEB-DL|HD)/gi, '')
          .replace(/\s+/g, ' ')
          .trim();

        if (!cleanTitle || cleanTitle.length < 2) cleanTitle = rawTitle;
        seen.add(href);
        items.push({
          title: cleanTitle,
          poster: poster,
          url: href,
          year: y ? y[0] : '2026',
          quality: q ? q[0].toUpperCase() : 'HD',
          sourceId: 'elif'
        });
      });
      return JSON.stringify(items);
    })();
  ''';

  static const String extractServersJs = r'''
    (function() {
      window.open = function() { return null; };
      // في اليف فيديو، المشغل أو السيرفرات تكون موجودة في الصفحة مباشرة أو بعد الضغط على المشغل
      var srvs = [], seen = new Set(), idx = 0;
      document.querySelectorAll('button, a, li, div').forEach(function(b) {
        if (b.children.length > 1 || b.closest('header, nav, footer')) return;
        var t = (b.innerText || '').trim().replace(/\s+/g, ' ');
        if (/^سيرفر\s*\d+$/i.test(t) && !seen.has(t)) {
          seen.add(t);
          b.setAttribute('data-elif-srv', idx);
          srvs.push({ name: t, index: idx });
          idx++;
        }
      });

      // إذا لم تظهر أزرار السيرفرات بعد، نضيف خيار "المشغل الرئيسي" ليقوم الكود بالضغط على زر التشغيل الأحمر وعزله
      if (srvs.length === 0) {
        srvs.push({ name: 'سيرفر المشاهدة الرئيسي (HD)', index: 0 });
      }

      var desc = document.querySelector('p, .description, [class*="desc"]');
      return JSON.stringify({
        servers: srvs,
        story: desc ? desc.innerText.trim() : 'مشاهدة ممتعة عبر تطبيق Fox Movie.'
      });
    })();
  ''';

  static String isolateJs(int serverIndex) {
    return '''
      (function() {
        window.open = function() { return null; };

        // 1. إذا كان هناك زر سيرفر محدد نضغطه
        var srvBtn = document.querySelector('[data-elif-srv="$serverIndex"]');
        if (srvBtn) {
          srvBtn.click();
        } else {
          // 2. الضغط على زر التشغيل الأحمر في منتصف مشغل اليف فيديو
          var playBtn = document.querySelector('.jw-display-icon-container, .vjs-big-play-button, button[aria-label*="Play"], [class*="play"]');
          if (playBtn) playBtn.click();
        }

        // 3. عزل إطار الفيديو وحذف إعلانات BONUS والنوافذ المنبثقة
        setTimeout(function() {
          if (!document.getElementById('fox-elif-isolate')) {
            var s = document.createElement('style');
            s.id = 'fox-elif-isolate';
            s.innerHTML = 'body > *:not(iframe):not(video):not(.jwplayer):not(.video-js) { display: none !important; opacity: 0 !important; pointer-events: none !important; } html, body { background: #000 !important; margin: 0 !important; padding: 0 !important; overflow: hidden !important; } iframe, video, .jwplayer, .video-js { position: fixed !important; top: 0 !important; left: 0 !important; width: 100vw !important; height: 100vh !important; z-index: 2147483647 !important; border: none !important; background: #000 !important; display: block !important; opacity: 1 !important; pointer-events: auto !important; }';
            document.head.appendChild(s);
          }
          var t = document.querySelector('iframe[src*="http"], video, .jwplayer, .video-js');
          if (t) {
            document.body.appendChild(t);
            var v = t.tagName === 'VIDEO' ? t : t.querySelector('video');
            if (v) v.play().catch(function(){});
          }
        }, 900);
      })();
    ''';
  }
}
