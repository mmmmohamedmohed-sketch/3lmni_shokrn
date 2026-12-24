import 'dart:async';
import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';
import '../config/selectors.dart';
import '../models/media_models.dart';

class WebBridge {
  static final WebBridge instance = WebBridge._();
  WebBridge._();

  late final WebViewController controller;
  bool _ready = false;
  Completer<void>? _loader;

  void init() {
    if (_ready) return;
    _ready = true;

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent('Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36')
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (_loader != null && !_loader!.isCompleted) _loader!.complete();
          },
          onNavigationRequest: (req) {
            final uri = Uri.tryParse(req.url), u = req.url.toLowerCase();
            if (uri == null) return NavigationDecision.prevent;
            const ads = ['doubleclick', 'adservice', 'popads', 'popcash', 'propellerads', 'forex', 'adsterra', 'onclickads', 'exoclick'];
            if (ads.any(u.contains)) return NavigationDecision.prevent;
            if (req.isMainFrame && !uri.host.contains(SiteConfig.host)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );
  }

  Future<void> _go(String url) async {
    init();
    _loader = Completer<void>();
    await controller.loadRequest(Uri.parse(url));
    await _loader!.future.timeout(const Duration(seconds: 8), onTimeout: () {});
    await Future.delayed(const Duration(milliseconds: 250));
  }

  Future<List<MovieItem>> fetchMoviesPage({int page = 1, String? category}) async {
    String target = SiteConfig.moviesUrl;
    if (category != null && category.isNotEmpty) {
      target = '$target?category=$category&page=$page';
    } else if (page > 1) {
      target = '$target?page=$page';
    }
    await _go(target);
    return _extractCardsFromDOM();
  }

  // ربط البحث مباشرة بخانة البحث الحقيقية داخل الموقع
  Future<List<MovieItem>> searchInSite(String query) async {
    await _go(SiteConfig.moviesUrl);
    final safeQ = jsonEncode(query.trim());
    final jsSearch = '''
      (function() {
        var inp = document.querySelector('input[type="search"], input[name="s"], input[name="search"], input[placeholder*="بحث"]');
        if (inp) {
          inp.value = $safeQ;
          inp.dispatchEvent(new Event('input', { bubbles: true }));
          inp.dispatchEvent(new Event('change', { bubbles: true }));
          var form = inp.closest('form');
          if (form) { form.submit(); return 'submitted'; }
          var btn = document.querySelector('button[type="submit"], .search-btn, [class*="search"] button');
          if (btn) { btn.click(); return 'clicked'; }
        }
        return 'fallback';
      })();
    ''';
    try {
      final status = await controller.runJavaScriptReturningResult(jsSearch);
      if (status.toString().contains('fallback')) {
        await _go('${SiteConfig.moviesUrl}?search=${Uri.encodeComponent(query.trim())}');
      } else {
        await Future.delayed(const Duration(milliseconds: 1100));
      }
    } catch (_) {}
    return _extractCardsFromDOM();
  }

  Future<List<MovieItem>> _extractCardsFromDOM() async {
    const js = '''
      (function() {
        var items = [], seen = new Set();
        document.querySelectorAll('a[href*="/movie/"], a[href*="/watch/"]').forEach(function(a) {
          var href = a.href;
          if (!href || seen.has(href)) return;
          var card = a.closest('article, div[class*="card"], div[class*="item"], div[class*="movie"], div[class*="post"]') || a.parentElement;
          var img = (card ? card.querySelector('img') : null) || a.querySelector('img');
          if (!img) return;
          var poster = img.getAttribute('data-src') || img.getAttribute('data-lazy-src') || img.src || '';
          if (!poster || poster.startsWith('data:')) return;
          var titleEl = card ? card.querySelector('h2, h3, h4, [class*="title"]') : null;
          var title = (titleEl ? titleEl.innerText : (img.alt || a.title || '')).trim();
          if (!title || title.length < 2) return;
          var txt = card ? card.innerText : '';
          var y = txt.match(/20\\d{2}/);
          var q = txt.match(/(1080p|720p|480p|WEB-DL|Blu-ray|HDCAM|HD)/i);
          seen.add(href);
          items.push({
            title: title.split('\\n')[0].trim(),
            poster: poster,
            url: href,
            year: y ? y[0] : '2026',
            quality: q ? q[0].toUpperCase() : 'HD'
          });
        });
        return JSON.stringify(items);
      })();
    ''';
    try {
      final res = await controller.runJavaScriptReturningResult(js);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) raw = jsonDecode(raw);
      final List<dynamic> list = jsonDecode(raw);
      return list.map((e) => MovieItem(
        title: e['title'] ?? '',
        poster: e['poster'] ?? '',
        url: e['url'] ?? '',
        year: e['year'] ?? '2026',
        quality: e['quality'] ?? 'HD',
      )).toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> loadDetailsAndServers(String url) async {
    await _go(url);
    const js = '''
      (function() {
        window.open = function() { return null; };
        var watchBtn = Array.from(document.querySelectorAll('a, button')).find(el =>
          (el.innerText || '').includes('مشاهدة') || (el.href || '').includes('/watch/')
        );
        if (watchBtn && watchBtn.href && !window.location.href.includes('/watch/')) {
          return JSON.stringify({ redirect: watchBtn.href });
        }
        var servers = [], idx = 0;
        document.querySelectorAll('button, li, a, div[data-src], div[data-url]').forEach(function(b) {
          var t = (b.innerText || '').trim();
          if (/^(1080p|720p|480p|360p|UQload|Abyss|Vidmoly|Anafast|VidSpeed|MP4Plus|Vidara|Byse|Vidoba|سيرفر)/i.test(t) && t.length < 25) {
            b.setAttribute('data-fox-srv', idx);
            servers.push({ name: t.replace(/\\n/g, ' '), index: idx });
            idx++;
          }
        });
        var desc = document.querySelector('p, [class*="story"], [class*="desc"], [class*="synopsis"]');
        return JSON.stringify({
          servers: servers,
          story: desc ? desc.innerText.trim() : 'مشاهدة ممتعة بجودة عالية عبر تطبيق Fox Movie.'
        });
      })();
    ''';
    try {
      final res = await controller.runJavaScriptReturningResult(js);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) raw = jsonDecode(raw);
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (map['redirect'] != null) return loadDetailsAndServers(map['redirect']);
      final srvs = (map['servers'] as List? ?? []).map((s) => ServerItem(name: s['name'], index: s['index'])).toList();
      return {'servers': srvs, 'story': map['story'] ?? ''};
    } catch (_) {
      return {'servers': <ServerItem>[], 'story': ''};
    }
  }

  Future<void> activateQualityAndIsolate(int serverIndex) async {
    final js = '''
      (function() {
        window.open = function() { return null; };
        var btn = document.querySelector('[data-fox-srv="$serverIndex"]');
        if (btn) btn.click();

        setTimeout(function() {
          if (!document.getElementById('fox-isolate')) {
            var s = document.createElement('style');
            s.id = 'fox-isolate';
            s.innerHTML = `
              body > *:not(iframe):not(video) { display: none !important; }
              html, body { background: #000 !important; margin: 0 !important; padding: 0 !important; overflow: hidden !important; }
              iframe, video {
                position: fixed !important; top: 0 !important; left: 0 !important;
                width: 100vw !important; height: 100vh !important;
                z-index: 2147483647 !important; border: none !important; background: #000 !important;
              }
            `;
            document.head.appendChild(s);
          }
          var target = document.querySelector('iframe[src*="http"], video');
          if (target) {
            document.body.appendChild(target);
            if (target.tagName === 'VIDEO') {
              target.play().catch(function(){});
            }
          }
        }, 700);
      })();
    ''';
    try { await controller.runJavaScript(js); } catch (_) {}
  }
}
