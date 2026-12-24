import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  late final WebViewController _ctrl;
  bool _isReady = false;
  bool _isLandscape = false;
  bool _searched = false;

  @override
  void initState() {
    super.initState();
    _ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _isReady = false);
          },
          onPageFinished: (_) async {
            if (!_searched) {
              try {
                final t = await _ctrl.runJavaScriptReturningResult("document.body.innerText");
                if (t.toString().contains("404") || t.toString().contains("غير موجوده")) {
                  _searched = true;
                  final q = widget.movie.name.replaceAll(RegExp(r'\(\d{4}\)'), '').trim();
                  _ctrl.loadRequest(
                    Uri.parse("${ApiConfig.egyDeadDomain}/?s=${Uri.encodeComponent(q)}"),
                    headers: ApiConfig.headers,
                  );
                  return;
                }
              } catch (_) {}
            }
            await _cleanAndIsolate();
            await Future.delayed(const Duration(milliseconds: 500));
            if (mounted) setState(() => _isReady = true);
          },
          onNavigationRequest: (r) {
            final u = r.url.toLowerCase();
            if (u.contains("egydead") ||
                u.contains("embed") ||
                u.contains("player") ||
                u.contains("vid") ||
                u.contains("stream") ||
                u.contains("ok.ru") ||
                u.contains("uqload") ||
                u.contains("dood")) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadRequest(Uri.parse(_buildUrl(widget.movie.id)), headers: ApiConfig.headers);
  }

  Future<void> _cleanAndIsolate({bool forceIsolate = false}) async {
    final String js = """
      (function() {
        window.open = function() { return null; };
        var style = document.createElement('style');
        style.innerHTML = 'header, footer, nav, .header, .footer, .navbar, .ads, .ad, #header, #footer, .breadcrumb, .copyright { display: none !important; opacity: 0 !important; } body { background: #000 !important; margin: 0 !important; padding-top: 50px !important; }';
        document.head.appendChild(style);

        var p = document.querySelector('iframe[src*="embed"], iframe[src*="player"], iframe[src*="vid"], iframe[src*="ok.ru"], iframe[src*="uqload"], .watch-box iframe, video');
        if (p && (p.offsetHeight > 180 || $forceIsolate)) {
          document.body.innerHTML = '';
          document.body.style.cssText = 'margin:0;padding:0;background:#000;display:flex;align-items:center;justify-content:center;height:100vh;width:100vw;overflow:hidden;';
          p.style.cssText = 'width:100vw;height:100vh;border:none;position:fixed;top:0;left:0;';
          document.body.appendChild(p);
        }
      })();
    """;
    try {
      await _ctrl.runJavaScript(js);
    } catch (_) {}
  }

  String _buildUrl(String raw) {
    if (raw.trim().isEmpty) return "${ApiConfig.egyDeadDomain}/";
    try {
      String c = raw.trim().replaceFirst(RegExp(r'^(sub_|cat_)'), '');
      for (int i = 0; i < 3; i++) {
        if (c.startsWith("/") || c.startsWith("http")) break;
        String padded = c;
        if (padded.length % 4 > 0) padded += '=' * (4 - padded.length % 4);
        c = utf8.decode(base64Decode(padded)).trim();
      }
      c = Uri.decodeFull(c).trim().replaceAll(' ', '%20');
      if (c.startsWith("http")) return c;
      if (c.isNotEmpty) return ApiConfig.egyDeadDomain + (c.startsWith("/") ? c : "/$c");
    } catch (_) {}
    final q = widget.movie.name.replaceAll(RegExp(r'\(\d{4}\)'), '').trim();
    return "${ApiConfig.egyDeadDomain}/?s=${Uri.encodeComponent(q)}";
  }

  void _toggleOrientation() {
    setState(() => _isLandscape = !_isLandscape);
    if (_isLandscape) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            WebViewWidget(controller: _ctrl),
            if (!_isReady)
              Container(
                color: const Color(0xFF0F1014),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: Color(0xFFE50914)),
                      const SizedBox(height: 16),
                      Text(
                        "جاري تشغيل ${widget.movie.name}...",
                        style: const TextStyle(color: Colors.white, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(
                        widget.movie.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.crop_free, color: Colors.white70),
                      tooltip: "عزل الفيديو",
                      onPressed: () => _cleanAndIsolate(forceIsolate: true),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white70),
                      onPressed: () => _ctrl.reload(),
                    ),
                    IconButton(
                      icon: Icon(
                        _isLandscape ? Icons.fullscreen_exit : Icons.fullscreen,
                        color: const Color(0xFFE50914),
                      ),
                      onPressed: _toggleOrientation,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
