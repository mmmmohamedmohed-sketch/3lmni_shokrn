import 'dart:async';
import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/models/media_models.dart';

class QfilmEngine {
  static final QfilmEngine instance = QfilmEngine._();
  QfilmEngine._();

  static const String id = 'qfilm';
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
          'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36')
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
              '1xbet'
            ];
            if (ads.any((a) => u.contains(a))) {
              return NavigationDecision.prevent;
            }
            if (req.isMainFrame && !uri.host.endsWith(host)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );
  }

  Future<void> _go(String url) async {
    init();
    if (_loader != null && !_loader!.isCompleted) {
      _loader!.complete();
    }
    _loader = Completer<void>();
    await controller.loadRequest(Uri.parse(url));
    await _loader!.future.timeout(const Duration(seconds: 7), onTimeout: () {});
  }

  Future<List<MovieItem>> fetchMovies({int page = 1}) async {
    final target = page == 1 ? moviesUrl : '$moviesUrl?page=$page';
    await _go(target);
    return _parseCards();
  }

  Future<List<MovieItem>> searchMovies(String query) async {
    final qTrim = query.trim();
    if (qTrim.isEmpty) return [];
    final searchUrl = '$moviesUrl?search=${Uri.encodeComponent(qTrim)}';
    await _go(searchUrl);
    var results = await _parseCards();
    if (results.isEmpty) {
      final fallbackUrl = '$baseUrl/?s=${Uri.encodeComponent(qTrim)}';
      await _go(fallbackUrl);
      results = await _parseCards();
    }
    return results;
  }

  Future<List<MovieItem>> _parseCards() async {
    const js = r"""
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

    try {
      final res = await controller.runJavaScriptReturningResult(js);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) {
        raw = jsonDecode(raw);
      }
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => MovieItem(
                title: e['title'] ?? '',
                poster: e['poster'] ?? '',
                url: e['url'] ?? '',
                year: e['year'] ?? '2026',
                quality: e['quality'] ?? 'HD',
                sourceId: id,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> loadDetailsAndServers(String url) async {
    await _go(url);
    List<ServerItem> allServers = [];
    String story = '';

    const js = r"""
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

    try {
      final res = await controller.runJavaScriptReturningResult(js);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) {
        raw = jsonDecode(raw);
      }
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (map['redirect'] != null) {
        return loadDetailsAndServers(map['redirect']);
      }

      final rawList = (map['servers'] as List? ?? [])
          .map((s) => ServerItem(
                name: s['name'],
                index: s['index'],
                customUrl: url,
                customSourceId: id,
              ))
          .toList();

      rawList.sort((a, b) =>
          _qualityPriority(a.name).compareTo(_qualityPriority(b.name)));
      allServers.addAll(rawList);
      story = map['story'] ?? '';
    } catch (_) {}

    return {'servers': allServers, 'story': story};
  }

  int _qualityPriority(String name) {
    final n = name.toLowerCase();
    if (n.contains('1080')) return 1;
    if (n.contains('720')) return 2;
    if (n.contains('480')) return 3;
    if (n.contains('360')) return 4;
    return 5;
  }

  Future<void> activateQualityAndIsolate(int serverIndex,
      {String? customUrl}) async {
    if (customUrl != null && customUrl.isNotEmpty) {
      await _go(customUrl);
    }
    final js = """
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
    try {
      await controller.runJavaScript(js);
    } catch (_) {}
  }
}
