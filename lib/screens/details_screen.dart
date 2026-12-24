import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../config/api_config.dart';
import '../models/movie_model.dart';

class DetailsScreen extends StatefulWidget {
  final MovieModel movie;

  const DetailsScreen({super.key, required this.movie});

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  late final WebViewController _webViewController;
  bool _isWebLoading = true;
  bool _showPlayer = false;
  bool _triedFallbackSearch = false;
  late String _resolvedWatchUrl;

  @override
  void initState() {
    super.initState();
    _resolvedWatchUrl = _decodeAndBuildMovieUrl(widget.movie.id);

    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0F1014))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            if (mounted) {
              setState(() => _isWebLoading = true);
            }
          },
          onPageFinished: (String url) async {
            if (mounted) {
              setState(() => _isWebLoading = false);
            }
            // التحقق إذا كانت الصفحة المفتوحة هي صفحة 404 للانتقال تلقائياً لنتائج البحث
            if (!_triedFallbackSearch) {
              try {
                final pageText = await _webViewController
                    .runJavaScriptReturningResult("document.body.innerText");
                if (pageText.toString().contains("404") ||
                    pageText.toString().contains("غير موجوده")) {
                  _triedFallbackSearch = true;
                  final cleanTitle = widget.movie.name
                      .replaceAll(RegExp(r'\(\d{4}\)'), '')
                      .trim();
                  final searchUrl =
                      "${ApiConfig.egyDeadDomain}/?s=${Uri.encodeComponent(cleanTitle)}";
                  _webViewController.loadRequest(
                    Uri.parse(searchUrl),
                    headers: ApiConfig.headers,
                  );
                }
              } catch (_) {}
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            if (request.url.startsWith("http://") ||
                request.url.startsWith("https://")) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadRequest(
        Uri.parse(_resolvedWatchUrl),
        headers: ApiConfig.headers,
      );
  }

  String _decodeAndBuildMovieUrl(String rawId) {
    if (rawId.trim().isEmpty) {
      return "${ApiConfig.egyDeadDomain}/";
    }

    try {
      String cleanId = rawId.trim();
      if (cleanId.startsWith("sub_")) {
        cleanId = cleanId.substring(4);
      } else if (cleanId.startsWith("cat_")) {
        cleanId = cleanId.substring(4);
      }

      int remainder = cleanId.length % 4;
      if (remainder > 0) {
        cleanId += '=' * (4 - remainder);
      }

      String step1 = utf8.decode(base64Decode(cleanId)).trim();
      String realPath = Uri.decodeFull(step1).trim();

      if (realPath.startsWith("http://") || realPath.startsWith("https://")) {
        return Uri.encodeFull(realPath);
      }

      if (realPath.isNotEmpty) {
        final fullUrl = ApiConfig.egyDeadDomain +
            (realPath.startsWith("/") ? realPath : "/$realPath");
        return Uri.encodeFull(fullUrl);
      }
    } catch (_) {}

    final fallbackTitle =
        widget.movie.name.replaceAll(RegExp(r'\(\d{4}\)'), '').trim();
    return "${ApiConfig.egyDeadDomain}/?s=${Uri.encodeComponent(fallbackTitle)}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1014),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16181F),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          widget.movie.name,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
      body: _showPlayer
          ? Stack(
              children: [
                WebViewWidget(controller: _webViewController),
                if (_isWebLoading)
                  const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFE50914),
                    ),
                  ),
              ],
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 360,
                      child: CachedNetworkImage(
                        imageUrl: widget.movie.image,
                        httpHeaders: ApiConfig.headers,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: const Color(0xFF1A1D26),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFFE50914),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: const Color(0xFF1A1D26),
                          child: const Icon(
                            Icons.movie,
                            color: Colors.white38,
                            size: 64,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.movie.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1D26),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildInfoBadge(
                            Icons.category, "التصنيف: ${widget.movie.cat}"),
                        _buildInfoBadge(Icons.hd, "جودة عالية"),
                        _buildInfoBadge(Icons.subtitles, "مترجم / عربي"),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE50914),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.play_circle_fill, size: 28),
                    label: const Text(
                      "مشاهدة الفيلم الآن",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        _showPlayer = true;
                      });
                    },
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoBadge(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFFE50914), size: 18),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ],
    );
  }
}
