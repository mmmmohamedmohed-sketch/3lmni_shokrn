import 'dart:async';
import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/models/media_models.dart';
import 'movies_js_scripts.dart';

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
      ..setUserAgent('Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36')
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (_loader != null && !_loader!.isCompleted) _loader!.complete();
          },
          onNavigationRequest: (req) {
            final uri = Uri.tryParse(req.url);
            final u = req.url.toLowerCase();
            if (uri == null) return NavigationDecision.prevent;
            const ads = ['doubleclick', 'adservice', 'popads', 'popcash', 'propellerads', 'forex', 'adsterra', 'onclickads', 'exoclick'];
            if (ads.any(u.contains)) return NavigationDecision.prevent;
            if (req.isMainFrame && !uri.host.contains(host)) return NavigationDecision.prevent;
            return NavigationDecision.navigate;
          },
        ),
      );
  }

  Future<void> _go(String url) async {
    init();
    _loader = Completer<void>();
    await controller.loadRequest(Uri.parse(url));
    await _loader!.future.timeout(const Duration(seconds: 7), onTimeout: () {});
    // إجبار الصفحة على التمرير لأسفل لتحميل كل البطاقات والصور المخفية (Lazy Load / AJAX)
    try {
      await controller.runJavaScript('window.scrollTo(0, document.body.scrollHeight);');
      await Future.delayed(const Duration(milliseconds: 500));
      await controller.runJavaScript('window.scrollTo(0, 0);');
    } catch (_) {}
  }

  Future<List<MovieItem>> fetchMoviesPage({int page = 1}) async {
    final target = page == 1 ? moviesUrl : '$moviesUrl?page=$page';
    await _go(target);
    return _parseCards();
  }

  Future<List<MovieItem>> searchMovies(String query) async {
    final encoded = Uri.encodeComponent(query.trim());
    // البحث المباشر في رابط البحث الشامل للموقع ليجلب كل الأجزاء فوراً
    await _go('$moviesUrl?search=$encoded');
    var list = await _parseCards();
    if (list.length <= 1) {
      await _go('$baseUrl/?s=$encoded');
      final fallbackList = await _parseCards();
      if (fallbackList.length > list.length) list = fallbackList;
    }
    return list;
  }

  Future<List<MovieItem>> _parseCards() async {
    try {
      final res = await controller.runJavaScriptReturningResult(MoviesJsScripts.extractCards);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) raw = jsonDecode(raw);
      return (jsonDecode(raw) as List).map((e) => MovieItem(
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
    try {
      final res = await controller.runJavaScriptReturningResult(MoviesJsScripts.extractDetailsAndServers);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) raw = jsonDecode(raw);
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (map['redirect'] != null) return loadDetailsAndServers(map['redirect']);

      final rawList = (map['servers'] as List? ?? []).map((s) => ServerItem(name: s['name'], index: s['index'])).toList();
      rawList.sort((a, b) => _qualityPriority(a.name).compareTo(_qualityPriority(b.name)));
      return {'servers': rawList, 'story': map['story'] ?? ''};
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
    return 5;
  }

  Future<bool> activateQualityAndIsolate(int serverIndex) async {
    final js = MoviesJsScripts.isolatePlayerScript(serverIndex);
    try {
      for (int i = 0; i < 6; i++) {
        final res = await controller.runJavaScriptReturningResult(js);
        if (res.toString().contains('isolated')) return true;
        await Future.delayed(const Duration(milliseconds: 300));
      }
    } catch (_) {}
    return true;
  }
}
