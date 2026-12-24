import 'dart:async';
import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/models/media_models.dart';
import 'sources/mycima_source.dart';
import 'sources/qfilm_source.dart';

class MoviesEngine {
  static final MoviesEngine instance = MoviesEngine._();
  MoviesEngine._();

  static String get baseUrl1 => QfilmSource.baseUrl;
  static String get baseUrl2 => MycimaSource.baseUrl;
  static String get baseUrl => QfilmSource.baseUrl;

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
            const ads = ['doubleclick', 'adservice', 'popads', 'popcash', 'propellerads', 'forex', 'adsterra', 'onclickads', 'exoclick', '1xbet'];
            if (ads.any(u.contains)) return NavigationDecision.prevent;
            if (req.isMainFrame && !uri.host.contains(QfilmSource.host) && !uri.host.contains(MycimaSource.host)) {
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
    await _loader!.future.timeout(const Duration(seconds: 7), onTimeout: () {});
  }

  // جلب أفلام الموقع الأول ثم الموقع الثاني ودمجهما بذكاء
  Future<List<MovieItem>> fetchFromQfilm({int page = 1}) async {
    final target = page == 1 ? QfilmSource.moviesUrl : '${QfilmSource.moviesUrl}?page=$page';
    await _go(target);
    return _parseCards(QfilmSource.extractCardsJs, QfilmSource.id);
  }

  Future<List<MovieItem>> fetchFromMycima({int page = 1}) async {
    final target = page == 1 ? MycimaSource.moviesUrl : '${MycimaSource.moviesUrl}&page=$page';
    await _go(target);
    return _parseCards(MycimaSource.extractCardsJs, MycimaSource.id);
  }

  // البحث الموحد في الموقعين معاً بزر واحد
  Future<List<MovieItem>> searchMovies(String query) async {
    final List<MovieItem> results = [];
    final qTrim = query.trim();
    final safeQ = jsonEncode(qTrim);

    // 1. البحث في الموقع الأول (qfilm)
    await _go(QfilmSource.moviesUrl);
    final js1 = '''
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
      final res1 = await controller.runJavaScriptReturningResult(js1);
      if (res1.toString().contains('no')) {
        await _go('${QfilmSource.moviesUrl}?search=${Uri.encodeComponent(qTrim)}');
      } else {
        await Future.delayed(const Duration(milliseconds: 900));
      }
      results.addAll(await _parseCards(QfilmSource.extractCardsJs, QfilmSource.id));
    } catch (_) {}

    // 2. البحث في الموقع الثاني (mycima)
    await _go('${MycimaSource.baseUrl}/search.php?keywords=${Uri.encodeComponent(qTrim)}');
    var mycimaRes = await _parseCards(MycimaSource.extractCardsJs, MycimaSource.id);
    if (mycimaRes.isEmpty) {
      await _go('${MycimaSource.baseUrl}/?s=${Uri.encodeComponent(qTrim)}');
      mycimaRes = await _parseCards(MycimaSource.extractCardsJs, MycimaSource.id);
    }
    results.addAll(mycimaRes);

    return results;
  }

  Future<List<MovieItem>> _parseCards(String script, String defaultSource) async {
    try {
      final res = await controller.runJavaScriptReturningResult(script);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) raw = jsonDecode(raw);
      return (jsonDecode(raw) as List).map((e) => MovieItem(
        title: e['title'] ?? '',
        poster: e['poster'] ?? '',
        url: e['url'] ?? '',
        year: e['year'] ?? '2026',
        quality: e['quality'] ?? 'HD',
        sourceId: e['sourceId'] ?? defaultSource,
      )).toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> loadDetailsAndServers(
    String url, {
    String sourceId = 'qfilm',
    String? secondaryUrl,
    String? secondarySourceId,
  }) async {
    await _go(url);
    final script = sourceId == MycimaSource.id ? MycimaSource.extractServersJs : QfilmSource.extractServersJs;

    List<ServerItem> allServers = [];
    String story = '';

    try {
      final res = await controller.runJavaScriptReturningResult(script);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) raw = jsonDecode(raw);
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (map['redirect'] != null) {
        return loadDetailsAndServers(map['redirect'], sourceId: sourceId, secondaryUrl: secondaryUrl, secondarySourceId: secondarySourceId);
      }

      final rawList = (map['servers'] as List? ?? []).map((s) => ServerItem(
        name: s['name'],
        index: s['index'],
        customUrl: url,
        customSourceId: sourceId,
      )).toList();

      if (sourceId == QfilmSource.id) {
        rawList.sort((a, b) => _qualityPriority(a.name).compareTo(_qualityPriority(b.name)));
      }
      allServers.addAll(rawList);
      story = map['story'] ?? '';
    } catch (_) {}

    // إذا كان الفيلم متوفراً في المصدر الثاني أيضاً، نضيف خيار المصدر الثاني للقائمة
    if (secondaryUrl != null && secondarySourceId != null) {
      allServers.add(
        ServerItem(
          name: 'المصدر 2 • سيرفر مباشر (HD)',
          index: 0,
          customUrl: secondaryUrl,
          customSourceId: secondarySourceId,
        ),
      );
    }

    return {'servers': allServers, 'story': story};
  }

  int _qualityPriority(String name) {
    final n = name.toLowerCase();
    if (n.contains('1080')) return 1;
    if (n.contains('720')) return 2;
    if (n.contains('480')) return 3;
    if (n.contains('360') || n.contains('300')) return 4;
    return 5;
  }

  Future<void> activateQualityAndIsolate(
    int serverIndex, {
    String sourceId = 'qfilm',
    String? customUrl,
  }) async {
    if (customUrl != null && customUrl.isNotEmpty) {
      await _go(customUrl);
    }
    final js = sourceId == MycimaSource.id ? MycimaSource.isolateJs() : QfilmSource.isolateJs(serverIndex);
    try {
      await controller.runJavaScript(js);
    } catch (_) {}
  }
}

