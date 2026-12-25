import 'dart:async';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/models/media_models.dart';
import 'sources/qfilm/qfilm_engine.dart';
import 'sources/mycima/mycima_engine.dart';
import 'sources/mycima/mycima_source.dart';

class MoviesEngine {
  static final MoviesEngine instance = MoviesEngine._();
  MoviesEngine._();

  static String get baseUrl1 => QfilmEngine.baseUrl;
  static String get baseUrl2 => MycimaSource.baseUrl;
  static String get baseUrl => QfilmEngine.baseUrl;

  WebViewController get controller => QfilmEngine.instance.controller;
  WebViewController get secondaryController => MycimaEngine.instance.controller;

  void init() {
    QfilmEngine.instance.init();
    MycimaEngine.instance.init();
  }

  Future<List<MovieItem>> fetchFromQfilm({int page = 1}) {
    return QfilmEngine.instance.fetchMovies(page: page);
  }

  Future<List<MovieItem>> fetchFromMycima({int page = 1}) {
    return MycimaEngine.instance.fetchMovies(page: page);
  }

  Future<List<MovieItem>> searchMovies(
    String query, {
    void Function(List<MovieItem> partial)? onPartialResults,
  }) async {
    final qTrim = query.trim();
    if (qTrim.isEmpty) return [];

    final List<MovieItem> combined = [];

    // تشغيل المحركين معاً بالتوازي وعرض نتائج الأسرع فوراً دون انتظار
    await Future.wait([
      QfilmEngine.instance.searchMovies(qTrim).then((qResults) {
        if (qResults.isNotEmpty) {
          combined.insertAll(0, qResults);
          if (onPartialResults != null) {
            onPartialResults(List<MovieItem>.from(combined));
          }
        }
      }),
      MycimaEngine.instance.searchMovies(qTrim).then((mResults) {
        if (mResults.isNotEmpty) {
          combined.addAll(mResults);
          if (onPartialResults != null) {
            onPartialResults(List<MovieItem>.from(combined));
          }
        }
      }),
    ]);

    return combined;
  }

  Future<Map<String, dynamic>> loadDetailsAndServers(
    String url, {
    String sourceId = 'qfilm',
    String? secondaryUrl,
    String? secondarySourceId,
  }) async {
    final List<ServerItem> allServers = [];
    String story = '';

    final primaryData = sourceId == MycimaSource.id
        ? await MycimaEngine.instance.loadDetailsAndServers(url)
        : await QfilmEngine.instance.loadDetailsAndServers(url);

    allServers.addAll(primaryData['servers'] as List<ServerItem>? ?? []);
    story = (primaryData['story'] as String? ?? '').trim();

    if (secondaryUrl != null && secondaryUrl.isNotEmpty) {
      allServers.add(
        ServerItem(
          name: 'المصدر 2 • سيرفر مباشر (HD)',
          index: 0,
          customUrl: secondaryUrl,
          customSourceId: secondarySourceId ?? MycimaSource.id,
        ),
      );
    }

    return {'servers': allServers, 'story': story};
  }

  Future<void> activateQualityAndIsolate(
    int serverIndex, {
    String sourceId = 'qfilm',
    String? customUrl,
  }) async {
    if (sourceId == MycimaSource.id) {
      await MycimaEngine.instance
          .activateQualityAndIsolate(serverIndex, customUrl: customUrl);
    } else {
      await QfilmEngine.instance
          .activateQualityAndIsolate(serverIndex, customUrl: customUrl);
    }
  }
}
