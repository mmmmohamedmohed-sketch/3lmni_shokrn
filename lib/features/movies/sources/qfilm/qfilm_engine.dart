import 'dart:async';
import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/models/media_models.dart';
import 'qfilm_js.dart';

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

    await _go(baseUrl);
    await Future.delayed(const Duration(milliseconds: 400));
    await controller.runJavaScript(QfilmJs.buildSearchScript(qTrim));
    await Future.delayed(const Duration(milliseconds: 1800));

    var results = await _parseCards();
    if (results.isEmpty) {
      await _go('$baseUrl/search/${Uri.encodeComponent(qTrim)}');
      await Future.delayed(const Duration(milliseconds: 700));
      results = await _parseCards();
    }
    return results;
  }

  Future<List<MovieItem>> _parseCards() async {
    try {
      final res =
          await controller.runJavaScriptReturningResult(QfilmJs.parseCards);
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

    try {
      final res =
          await controller.runJavaScriptReturningResult(QfilmJs.parseServers);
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
    try {
      await controller
          .runJavaScript(QfilmJs.buildIsolateScript(serverIndex));
    } catch (_) {}
  }
}
