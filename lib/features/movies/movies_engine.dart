import 'dart:async';
import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/models/media_models.dart';

class MoviesEngine {
  static final MoviesEngine instance = MoviesEngine._();
  MoviesEngine._();

  static const String host = 'qfilm.tv';
  static const String baseUrl = 'https://$host';
  static const String moviesUrl = '$baseUrl/movies';

  late final WebViewController controller;
  bool _ready = false;
  Completer<void>? _loader;

  void init() {
    if (_ready) return;
    _ready = true;

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (_loader != null && !_loader!.isCompleted) {
              _loader!.complete();
            }
          },
          onNavigationRequest: (req) {
            final uri = Uri.tryParse(req.url);
            final u = req.url.toLowerCase();
            if (uri == null) return NavigationDecision.prevent;

            const ads = [
              'doubleclick',
              'adservice',
              'popads',
              'popcash',
              'propellerads',
              'forex',
              'adsterra',
              'onclickads',
              'exoclick',
            ];
            if (ads.any(u.contains)) return NavigationDecision.prevent;

            if (req.isMainFrame && !uri.host.contains(host)) {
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
    await Future.delayed(const Duration(milliseconds: 300));
  }

  Future<List<MovieItem>> fetchMoviesPage({int page = 1}) async {
    final target = page == 1 ? moviesUrl : '$moviesUrl?page=$page';
    await _go(target);
    return _extractCards();
  }

  Future<List<MovieItem>> searchMovies(String query) async {
    await _go(moviesUrl);
    final safeQ = jsonEncode(query.trim());
    final js = '''
      (function() {
        var inp = document.querySelector('input[type="search"], input[name="s"], input[name="search"], input[placeholder*="بحث"]');
        if (inp) {
          inp.value = $safeQ;
          inp.dispatchEvent(new Event('input', { bubbles: true }));
          inp.dispatchEvent(new Event('change', { bubbles: true }));
          var f = inp.closest('form');
          if (f) { f.submit(); return 'ok'; }
          var b = document.querySelector('button[type="submit"], .search-btn, [class*="search"] button');
          if (b) { b.click(); return 'ok'; }
        }
        return 'no';
      })();
    ''';
    try {
      final res = await controller.runJavaScriptReturningResult(js);
      if (res.toString().contains('no')) {
        await _go('$moviesUrl?search=${Uri.encodeComponent(query.trim())}');
      } else {
        await Future.delayed(const Duration(milliseconds: 1100));
      }
    } catch (_) {}
    return _extractCards();
  }

  Future<List<MovieItem>> _extractCards() async {
    const js = r'''
      (function() {
        var items = [];
        var seen = new Set();
        var ig = /^(20\d{2}|1080p|720p|480p|360p|HD|WEB-DL|Blu-ray|مترجم|مدبلج|فيلم)$/i;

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
          var els = card ? Array.from(card.querySelectorAll('h1, h2, h3, h4, p, span, div')) : [];
          for (var el of els) {
            if (el.children.length === 0) {
              var t = (el.innerText || '').trim();
              if (t.length >= 2 && !ig.test(t) && !/^\d+(\.\d+)?$/.test(t)) {
                title = t;
                break;
              }
            }
          }
          if (!title) {
            title = (img.alt || a.title || '').replace(/مشاهدة|فيلم|مترجم|اون لاين/g, '').trim();
          }
          if (!title || title.length < 2) return;

          seen.add(href);
          items.push({
            title: title.split('\n')[0].trim(),
            poster: poster,
            url: href,
            year: y ? y[0] : '2026',
            quality: q ? q[0].toUpperCase() : '1080P'
          });
        });
        return JSON.stringify(items);
      })();
    ''';

    try {
      final res = await controller.runJavaScriptReturningResult(js);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) raw = jsonDecode(raw);
      return (jsonDecode(raw) as List)
          .map((e) => MovieItem(
                title: e['title'] ?? '',
                poster: e['poster'] ?? '',
                url: e['url'] ?? '',
                year: e['year'] ?? '2026',
                quality: e['quality'] ?? '1080P',
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> loadDetailsAndServers(String url) async {
    await _go(url);
    const js = r'''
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

        document.querySelectorAll('button, li, a, div[data-src], div[data-url], span').forEach(function(b) {
          if (b.children.length > 2) return;
          var t = (b.innerText || '').trim().replace(/\n/g, ' ');
          if (/^(1080p|720p|480p|360p|300p|UQload|Abyss|Vidmoly|Anafast|VidSpeed|MP4Plus|Vidara|Byse|Vidoba|Dood|Stream|Mixdrop|سيرفر)/i.test(t) && t.length < 25) {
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
          story: d ? d.innerText.trim() : 'مشاهدة ممتعة بأعلى جودة عبر تطبيق Fox Movie.'
        });
      })();
    ''';

    try {
      final res = await controller.runJavaScriptReturningResult(js);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) raw = jsonDecode(raw);
      final map = jsonDecode(raw) as Map<String, dynamic>;

      if (map['redirect'] != null) {
        return loadDetailsAndServers(map['redirect']);
      }

      final rawList = (map['servers'] as List? ?? [])
          .map((s) => ServerItem(name: s['name'], index: s['index']))
          .toList();

      // ترتيب الجودات بدقة: 1080 أولاً، ثم 720، ثم 480/360/300، وتحتها باقي السيرفرات كما هي
      rawList.sort((a, b) => _qualityPriority(a.name).compareTo(_qualityPriority(b.name)));

      return {
        'servers': rawList,
        'story': map['story'] ?? '',
      };
    } catch (_) {
      return {'servers': <ServerItem>[], 'story': ''};
    }
  }

  int _qualityPriority(String name) {
    final n = name.toLowerCase();
    if (n.contains('1080')) return 1;
    if (n.contains('720')) return 2;
    if (n.contains('480')) return 3;
    if (n.contains('360') || n.contains('300')) return 4;
    return 5; // باقي السيرفرات تبقى تحتهم بترتيبها الأصلي
  }

  Future<void> activateQualityAndIsolate(int serverIndex) async {
    final js = '''
      (function() {
        window.open = () => null;
        var btn = document.querySelector('[data-fox-srv="$serverIndex"]');
        if (!btn) {
          btn = Array.from(document.querySelectorAll('button, li, a')).find(e =>
            (e.innerText || '').toLowerCase().includes('1080p')
          );
        }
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
          var t = document.querySelector('iframe[src*="http"], video');
          if (t) {
            document.body.appendChild(t);
            if (t.tagName === 'VIDEO') t.play().catch(() => {});
          }
        }, 850);
      })();
    ''';
    try {
      await controller.runJavaScript(js);
    } catch (_) {}
  }
}
