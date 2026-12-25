import 'dart:async';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/models/media_models.dart';
import 'sources/qfilm/qfilm_engine.dart';
import 'sources/qfilm/qfilm_source.dart';
import 'sources/mycima/mycima_engine.dart';
import 'sources/mycima/mycima_source.dart';

class MoviesEngine {
  static final MoviesEngine instance = MoviesEngine._();
  MoviesEngine._();

  static String get baseUrl1 => QfilmSource.baseUrl;
  static String get baseUrl2 => MycimaSource.baseUrl;
  static String get baseUrl => QfilmSource.baseUrl;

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

    // 1. بحث كيو فيلم أولاً بأزراره وطريقته الأصلية وعرض النتيجة فوراً
    final qResults = await QfilmEngine.instance.searchMovies(qTrim);
    combined.addAll(qResults);
    if (onPartialResults != null && qResults.isNotEmpty) {
      onPartialResults(List<MovieItem>.from(combined));
    }

    // 2. بحث سيما وبس المستقل في جزء من الثانية وإضافة نتائجه تحتها
    final mResults = await MycimaEngine.instance.searchMovies(qTrim);
    combined.addAll(mResults);
    if (onPartialResults != null && mResults.isNotEmpty) {
      onPartialResults(List<MovieItem>.from(combined));
    }

    return combined;
  }

  Future<Map<String, dynamic>> loadDetailsAndServers({
    required String url,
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

  Future<void> activateQualityAndIsolate({
    required int serverIndex,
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
