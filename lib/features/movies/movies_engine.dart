import 'dart:async';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/models/media_models.dart';
import '../anime/anime_engine.dart';
import '../anime/anime_source.dart';
import 'sources/qfilm/qfilm_engine.dart';

class MoviesEngine {
  static final MoviesEngine instance = MoviesEngine._();
  MoviesEngine._();

  static String get baseUrl1 => QfilmEngine.baseUrl;
  static String get baseUrl2 => AnimeEngine.baseUrl;
  static String get baseUrl => QfilmEngine.baseUrl;

  WebViewController get controller => QfilmEngine.instance.controller;
  WebViewController get secondaryController => AnimeEngine.instance.controller;

  void init() {
    QfilmEngine.instance.init();
    // تأخير تهيئة محرك الأنمي ثانية واحدة حتى لا يتعارض مع إقلاع QFilm
    Future.delayed(const Duration(seconds: 1), () {
      AnimeEngine.instance.init();
    });
  }

  Future<List<MovieItem>> fetchFromQfilm({int page = 1}) {
    return QfilmEngine.instance.fetchMovies(page: page);
  }

  Future<List<MovieItem>> fetchFromMycima({int page = 1}) async {
    return [];
  }

  Future<List<MovieItem>> searchMovies(
    String query, {
    void Function(List<MovieItem> partial)? onPartialResults,
  }) async {
    final qTrim = query.trim();
    if (qTrim.isEmpty) return [];

    final results = await QfilmEngine.instance.searchMovies(qTrim);
    if (onPartialResults != null && results.isNotEmpty) {
      onPartialResults(results);
    }
    return results;
  }

  Future<Map<String, dynamic>> loadDetailsAndServers(
    String url, {
    String sourceId = 'qfilm',
    String? secondaryUrl,
    String? secondarySourceId,
  }) async {
    if (sourceId == AnimeSource.id) {
      return await AnimeEngine.instance.loadDetailsAndServers(url);
    }

    // نفس منطق QFilm الأصلي بتاعك بالظبط بدون أي تغيير
    final primaryData = await QfilmEngine.instance.loadDetailsAndServers(url);
    final allServers =
        List<ServerItem>.from((primaryData['servers'] as List?) ?? []);
    final story = (primaryData['story'] as String? ?? '').trim();

    return {'servers': allServers, 'story': story};
  }

  Future<void> activateQualityAndIsolate(
    int serverIndex, {
    String sourceId = 'qfilm',
    String? customUrl,
  }) async {
    if (sourceId == AnimeSource.id) {
      await AnimeEngine.instance
          .activateQualityAndIsolate(serverIndex, customUrl: customUrl);
    } else {
      await QfilmEngine.instance
          .activateQualityAndIsolate(serverIndex, customUrl: customUrl);
    }
  }
}
