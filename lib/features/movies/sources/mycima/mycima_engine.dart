import 'dart:async';
import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/models/media_models.dart';
import 'mycima_source.dart';

class MycimaEngine {
  static final MycimaEngine instance = MycimaEngine._();
  MycimaEngine._();

  static String get baseUrl => MycimaSource.baseUrl;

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
              '1xbet',
              'betwinner',
              'melbet'
            ];
            if (ads.any((a) => u.contains(a))) {
              return NavigationDecision.prevent;
            }

            if (req.isMainFrame &&
                !uri.host.endsWith(MycimaSource.rootDomain)) {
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
    await _loader!.future.timeout(const Duration(seconds: 8), onTimeout: () {});
    try {
      await controller.runJavaScript('window.scrollTo(0, 600);');
    } catch (_) {}
    await Future.delayed(const Duration(milliseconds: 1100));
  }

  Future<List<MovieItem>> fetchMovies({int page = 1}) async {
    final target = page == 1
        ? MycimaSource.moviesUrl
        : '${MycimaSource.moviesUrl}&page=$page';
    await _go(target);
    return _parseCards();
  }

  Future<List<MovieItem>> searchMovies(String query) async {
    final qTrim = query.trim();
    if (qTrim.isEmpty) return [];

    await Future.delayed(const Duration(milliseconds: 350));

    await _go(MycimaSource.moviesUrl);
    try {
      await controller.runJavaScript(MycimaSource.buildSearchScript(qTrim));
      await Future.delayed(const Duration(milliseconds: 1800));
    } catch (_) {}

    var results = await _parseCards();

    if (results.isEmpty) {
      final fallbackUrl =
          '${MycimaSource.baseUrl}/search.php?keywords=${Uri.encodeComponent(qTrim)}';
      await _go(fallbackUrl);
      results = await _parseCards();
    }

    return results;
  }

  Future<List<MovieItem>> _parseCards() async {
    try {
      final res = await controller
          .runJavaScriptReturningResult(MycimaSource.extractCardsJs);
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
                sourceId: MycimaSource.id,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> loadDetailsAndServers(String url) async {
    await _go(url);
    String activeUrl = url;

    // إذا كان الرابط صفحة تفاصيل (view.php)، انتقل تلقائياً لصفحة المشاهدة (watch.php)
    try {
      final watchRes = await controller
          .runJavaScriptReturningResult(MycimaSource.findWatchUrlJs);
      String watchUrl = watchRes.toString();
      if (watchUrl.startsWith('"') && watchUrl.endsWith('"')) {
        watchUrl = jsonDecode(watchUrl);
      }
      if (watchUrl.isNotEmpty && watchUrl.startsWith('http')) {
        activeUrl = watchUrl;
        await _go(activeUrl);
      }
    } catch (_) {}

    List<ServerItem> allServers = [];
    String story = '';

    try {
      final res = await controller
          .runJavaScriptReturningResult(MycimaSource.extractServersJs);
      String raw = res.toString();
      if (raw.startsWith('"') && raw.endsWith('"')) {
        raw = jsonDecode(raw);
      }
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rawList = (map['servers'] as List?) ?? [];
      allServers = rawList
          .map((s) => ServerItem(
                name: s['name'],
                index: s['index'],
                customUrl: activeUrl,
                customSourceId: MycimaSource.id,
              ))
          .toList();
      story = map['story'] ?? '';
    } catch (_) {}

    return {'servers': allServers, 'story': story};
  }

  Future<void> activateQualityAndIsolate(int serverIndex,
      {String? customUrl}) async {
    if (customUrl != null && customUrl.isNotEmpty) {
      await _go(customUrl);
    }
    try {
      await controller
          .runJavaScript(MycimaSource.isolateJs(serverIndex: serverIndex));
    } catch (_) {}
  }
}
