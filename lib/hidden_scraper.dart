import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class MovieItem {
  final String title;
  final String poster;
  final String url;
  final String year;
  final String quality;
  final String category;

  MovieItem({
    required this.title,
    required this.poster,
    required this.url,
    this.year = '2026',
    this.quality = 'HD',
    this.category = 'أفلام',
  });
}

class ServerItem {
  final String name;
  final int index;
  ServerItem({required this.name, required this.index});
}

class HiddenScraperService {
  static final HiddenScraperService instance = HiddenScraperService._();
  HiddenScraperService._();

  static const String host = 'qfilm.tv';
  static const String baseUrl = 'https://$host';
  static const String moviesUrl = '$baseUrl/movies';

  late final WebViewController controller;
  bool _initialized = false;
  Completer<void>? _pageLoadCompleter;

  void init() {
    if (_initialized) return;
    _initialized = true;

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (_pageLoadCompleter != null && !_pageLoadCompleter!.isCompleted) {
              _pageLoadCompleter!.complete();
            }
          },
          onNavigationRequest: (req) {
            final uri = Uri.tryParse(req.url);
            final u = req.url.toLowerCase();
            if (uri == null) return NavigationDecision.prevent;
            const bad = ['doubleclick', 'adservice', 'popads', 'popcash', 'propellerads', 'forex', 'adsterra', 'onclickads', 'exoclick'];
            if (bad.any(u.contains)) return NavigationDecision.prevent;
            if (req.isMainFrame && !uri.host.contains(host)) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );
  }

  Future<void> _loadAndWait(String url) async {
    init();
    _pageLoadCompleter = Completer<void>();
    await controller.loadRequest(Uri.parse(url));
    await _pageLoadCompleter!.future.timeout(
      const Duration(seconds: 12),
      onTimeout: () {},
    );
    await Future.delayed(const Duration(milliseconds: 900));
  }

  Future<List<MovieItem>> fetchMovies({String? customUrl}) async {
    await _loadAndWait(customUrl ?? moviesUrl);

    const js = '''
      (function() {
        var items = [];
        var seen = new Set();
        var links = document.querySelectorAll('a[href*="/movie/"], a[href*="/watch/"]');
        links.forEach(function(a) {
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

          var text = card ? card.innerText : '';
          var yearMatch = text.match(/20\\d{2}/);
          var qualMatch = text.match(/(1080p|720p|480p|WEB-DL|Blu-ray|HDCAM|HD)/i);

          seen.add(href);
          items.push({
            title: title.split('\\n')[0].trim(),
            poster: poster,
            url: href,
            year: yearMatch ? yearMatch[0] : '2026',
            quality: qualMatch ? qualMatch[0].toUpperCase() : 'HD'
          });
        });
        return JSON.stringify(items);
      })();
    ''';

    try {
      final res = await controller.runJavaScriptReturningResult(js);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) {
        raw = jsonDecode(raw);
      }
      final List<dynamic> decoded = jsonDecode(raw);
      return decoded
          .map((e) => MovieItem(
                title: e['title'] ?? '',
                poster: e['poster'] ?? '',
                url: e['url'] ?? '',
                year: e['year'] ?? '2026',
                quality: e['quality'] ?? 'HD',
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<MovieItem>> searchMovies(String query) async {
    final searchUrl = '$moviesUrl?search=${Uri.encodeComponent(query.trim())}';
    final results = await fetchMovies(customUrl: searchUrl);
    if (results.isNotEmpty) return results;
    return fetchMovies(customUrl: '$baseUrl/?s=${Uri.encodeComponent(query.trim())}');
  }

  Future<Map<String, dynamic>> loadMovieDetailsAndServers(String movieUrl) async {
    await _loadAndWait(movieUrl);

    const js = '''
      (function() {
        window.open = function() { return null; };
        var watchBtn = Array.from(document.querySelectorAll('a, button')).find(el => 
          (el.innerText || '').includes('مشاهدة') || (el.href || '').includes('/watch/')
        );
        if (watchBtn && watchBtn.href && !window.location.href.includes('/watch/')) {
          return JSON.stringify({ redirect: watchBtn.href });
        }

        var servers = [];
        var btns = document.querySelectorAll('button, li, a, div[data-src], div[data-url]');
        var idx = 0;
        btns.forEach(function(b) {
          var t = (b.innerText || '').trim();
          if (/^(1080p|720p|480p|360p|UQload|Abyss|Vidmoly|Anafast|VidSpeed|MP4Plus|Vidara|Byse|Vidoba|سيرفر)/i.test(t) && t.length < 25) {
            b.setAttribute('data-fox-srv', idx);
            servers.push({ name: t.replace(/\\n/g, ' '), index: idx });
            idx++;
          }
        });

        var descEl = document.querySelector('p, [class*="story"], [class*="desc"], [class*="synopsis"]');
        var story = descEl ? descEl.innerText.trim() : 'مشاهدة ممتعة بجودة عالية عبر تطبيق Fox Movie.';

        return JSON.stringify({ servers: servers, story: story });
      })();
    ''';

    try {
      final res = await controller.runJavaScriptReturningResult(js);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) raw = jsonDecode(raw);
      final map = jsonDecode(raw) as Map<String, dynamic>;

      if (map['redirect'] != null) {
        return loadMovieDetailsAndServers(map['redirect']);
      }

      final srvList = (map['servers'] as List? ?? [])
          .map((s) => ServerItem(name: s['name'], index: s['index']))
          .toList();

      return {
        'servers': srvList,
        'story': map['story'] ?? '',
      };
    } catch (_) {
      return {'servers': <ServerItem>[], 'story': ''};
    }
  }

  Future<void> selectServerAndIsolatePlayer(int serverIndex) async {
    final js = '''
      (function() {
        window.open = function() { return null; };
        var btn = document.querySelector('[data-fox-srv="$serverIndex"]');
        if (btn) btn.click();

        setTimeout(function() {
          if (!document.getElementById('fox-player-isolate')) {
            var s = document.createElement('style');
            s.id = 'fox-player-isolate';
            s.innerHTML = `
              body > *:not(iframe):not(video) { opacity: 0 !important; pointer-events: none !important; }
              iframe, video {
                position: fixed !important;
                top: 0 !important;
                left: 0 !important;
                width: 100vw !important;
                height: 100vh !important;
                z-index: 2147483647 !important;
                border: none !important;
                background: #000 !important;
                opacity: 1 !important;
                pointer-events: auto !important;
              }
            `;
            document.head.appendChild(s);
          }
          var target = document.querySelector('iframe[src*="http"], video');
          if (target) {
            document.body.appendChild(target);
          }
        }, 1200);
      })();
    ''';
    try {
      await controller.runJavaScript(js);
    } catch (_) {}
  }
}
