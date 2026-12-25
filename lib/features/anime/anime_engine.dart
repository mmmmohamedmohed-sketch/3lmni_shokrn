import 'dart:async';
import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/models/media_models.dart';
import 'anime_source.dart';

class AnimeEngine {
  static final AnimeEngine instance = AnimeEngine._();
  AnimeEngine._();

  static String get baseUrl => AnimeSource.baseUrl;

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
            final u = req.url.toLowerCase();
            // حظر جميع الإعلانات والنوافذ المنبثقة (مثل 1XBET)
            const ads = [
              '1xbet',
              'betwinner',
              'melbet',
              'doubleclick',
              'adservice',
              'popads',
              'popcash',
              'propellerads',
              'adsterra',
              'exoclick',
              'onclickads',
              'trafficjunky',
              'juicyads'
            ];
            if (ads.any((a) => u.contains(a))) {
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
      await controller.runJavaScript('window.scrollTo(0, 700);');
    } catch (_) {}
    await Future.delayed(const Duration(milliseconds: 900));
  }

  Future<List<MovieItem>> fetchAnime({int page = 1}) async {
    final target = page == 1
        ? AnimeSource.animeSeriesUrl
        : '${AnimeSource.animeSeriesUrl}page/$page/';
    await _go(target);
    return _parseCards();
  }

  Future<List<MovieItem>> searchAnime(String query) async {
    final qTrim = query.trim();
    if (qTrim.isEmpty) return [];

    // فتح صفحة الأنمي أولاً ثم استخدام مربع البحث الفعلي في الموقع (كما في الصورة 4)
    await _go(AnimeSource.animeSeriesUrl);
    try {
      if (_loader != null && !_loader!.isCompleted) {
        _loader!.complete();
      }
      _loader = Completer<void>();
      await controller.runJavaScript(AnimeSource.buildSearchScript(qTrim));
      await _loader!.future
          .timeout(const Duration(seconds: 7), onTimeout: () {});
      await Future.delayed(const Duration(milliseconds: 1200));
    } catch (_) {}

    return _parseCards();
  }

  Future<List<MovieItem>> _parseCards() async {
    try {
      final res = await controller
          .runJavaScriptReturningResult(AnimeSource.extractCardsJs);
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
                quality: e['quality'] ?? 'أنمي',
                sourceId: AnimeSource.id,
              ))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> loadDetailsAndServers(String url) async {
    await _go(url);
    String activeUrl = url;

    // الضغط على الزر الأحمر الكبير "المشاهده والتحميل" (مثل الصورة 5)
    try {
      final btnRes = await controller
          .runJavaScriptReturningResult(AnimeSource.clickWatchButtonJs);
      String rawBtn = btnRes.toString();
      if (rawBtn.startsWith('"') && rawBtn.endsWith('"')) {
        rawBtn = jsonDecode(rawBtn);
      }
      final btnMap = jsonDecode(rawBtn) as Map<String, dynamic>;
      if (btnMap['type'] == 'url' && (btnMap['value'] as String).isNotEmpty) {
        activeUrl = btnMap['value'];
        await _go(activeUrl);
      } else if (btnMap['type'] == 'clicked') {
        await Future.delayed(const Duration(milliseconds: 2000));
        final current = await controller.currentUrl();
        if (current != null && current.isNotEmpty) activeUrl = current;
      }
    } catch (_) {}

    List<ServerItem> allServers = [];
    String story = '';

    try {
      final res = await controller
          .runJavaScriptReturningResult(AnimeSource.extractServersJs);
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
                customSourceId: AnimeSource.id,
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
          .runJavaScript(AnimeSource.isolateJs(serverIndex: serverIndex));
    } catch (_) {}
  }
}
