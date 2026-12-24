import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FoxMovieApp());
}

class FoxMovieApp extends StatelessWidget {
  const FoxMovieApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fox Movie',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F1014),
        primaryColor: const Color(0xFFE50914),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: MainWebScreen(),
      ),
    );
  }
}

class MainWebScreen extends StatefulWidget {
  const MainWebScreen({super.key});

  @override
  State<MainWebScreen> createState() => _MainWebScreenState();
}

class _MainWebScreenState extends State<MainWebScreen> {
  late final WebViewController _ctrl;
  int _selectedIndex = 0;
  bool _isLoading = true;
  bool _isSearching = false;
  bool _isFullScreen = false;
  final TextEditingController _searchCtrl = TextEditingController();

  // بناء الدومين الأساسي بدون أي اختصار
  static const String _scheme = "https://";
  static const String _host = "cimanow.cc";
  static const String _baseDomain = "$_scheme$_host";

  // بناء الروابط الأربعة كاملة تلقائياً
  late final List<Map<String, String>> _tabs = [
    {
      "title": "الرئيسية",
      "url": "$_baseDomain/home/",
    },
    {
      "title": "الأفلام",
      "url": "$_baseDomain/category/${Uri.encodeComponent('الافلام')}/",
    },
    {
      "title": "الأحدث",
      "url": "$_baseDomain/${Uri.encodeComponent('الاحدث')}/",
    },
    {
      "title": "المسلسلات",
      "url": "$_baseDomain/category/${Uri.encodeComponent('المسلسلات')}/",
    },
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0F1014))
      ..setUserAgent(
          "Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36")
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (_) async {
            await _injectAppLook();
            if (mounted) setState(() => _isLoading = false);
          },
          onNavigationRequest: (NavigationRequest request) {
            final url = request.url.toLowerCase();
            if (url.contains("google.com") ||
                url.contains("play.google") ||
                url.contains("doubleclick") ||
                url.contains("adservice")) {
              return NavigationDecision.prevent;
            }
            if (url.startsWith("http://") || url.startsWith("https://")) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadRequest(Uri.parse(_tabs[0]["url"]!));
  }

  Future<void> _injectAppLook() async {
    const String js = """
      (function() {
        window.open = function() { return null; };
        var style = document.createElement('style');
        style.innerHTML = `
          header, footer, nav, .header, .footer, .navbar, #header, #footer, .copyright, .top-bar {
            display: none !important;
            height: 0 !important;
            opacity: 0 !important;
          }
          body {
            background-color: #0F1014 !important;
            padding-top: 0 !important;
            margin-top: 0 !important;
            -webkit-user-select: none;
            user-select: none;
          }
          ::-webkit-scrollbar { display: none; }
        `;
        document.head.appendChild(style);
      })();
    """;
    try {
      await _ctrl.runJavaScript(js);
    } catch (_) {}
  }

  void _onTabTapped(int index) {
    setState(() {
      _selectedIndex = index;
      _isSearching = false;
    });
    _ctrl.loadRequest(Uri.parse(_tabs[index]["url"]!));
  }

  void _performSearch(String query) {
    if (query.trim().isEmpty) return;
    final searchUrl = "$_baseDomain/?s=${Uri.encodeComponent(query.trim())}";
    setState(() => _isSearching = false);
    _ctrl.loadRequest(Uri.parse(searchUrl));
  }

  void _toggleFullScreen() {
    setState(() => _isFullScreen = !_isFullScreen);
    if (_isFullScreen) {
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
    _searchCtrl.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_isFullScreen) {
          _toggleFullScreen();
          return;
        }
        if (await _ctrl.canGoBack()) {
          await _ctrl.goBack();
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0F1014),
        appBar: _isFullScreen
            ? null
            : AppBar(
                backgroundColor: const Color(0xFF16181F),
                elevation: 0,
                title: _isSearching
                    ? TextField(
                        controller: _searchCtrl,
                        autofocus: true,
                        style: const TextStyle(color: Colors.white),
                        textInputAction: TextInputAction.search,
                        onSubmitted: _performSearch,
                        decoration: const InputDecoration(
                          hintText: "ابحث عن فيلم أو مسلسل...",
                          hintStyle: TextStyle(color: Colors.white54),
                          border: InputBorder.none,
                        ),
                      )
                    : const Row(
                        children: [
                          Icon(Icons.movie_filter, color: Color(0xFFE50914)),
                          SizedBox(width: 8),
                          Text(
                            "FOX MOVIE",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                actions: [
                  IconButton(
                    icon: Icon(_isSearching ? Icons.close : Icons.search, color: Colors.white),
                    onPressed: () {
                      setState(() {
                        if (_isSearching) _searchCtrl.clear();
                        _isSearching = !_isSearching;
                      });
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.fullscreen, color: Color(0xFFE50914)),
                    tooltip: "وضع السينما",
                    onPressed: _toggleFullScreen,
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white70),
                    onPressed: () => _ctrl.reload(),
                  ),
                ],
              ),
        body: Stack(
          children: [
            WebViewWidget(controller: _ctrl),
            if (_isLoading)
              const LinearProgressIndicator(
                color: Color(0xFFE50914),
                backgroundColor: Color(0xFF16181F),
                minHeight: 3,
              ),
            if (_isFullScreen)
              Positioned(
                top: 12,
                left: 12,
                child: FloatingActionButton.small(
                  backgroundColor: Colors.black54,
                  onPressed: _toggleFullScreen,
                  child: const Icon(Icons.fullscreen_exit, color: Colors.white),
                ),
              ),
          ],
        ),
        bottomNavigationBar: _isFullScreen
            ? null
            : BottomNavigationBar(
                backgroundColor: const Color(0xFF16181F),
                selectedItemColor: const Color(0xFFE50914),
                unselectedItemColor: Colors.white60,
                currentIndex: _selectedIndex,
                type: BottomNavigationBarType.fixed,
                onTap: _onTabTapped,
                items: const [
                  BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: "الرئيسية"),
                  BottomNavigationBarItem(icon: Icon(Icons.movie), label: "الأفلام"),
                  BottomNavigationBarItem(icon: Icon(Icons.whatshot), label: "الأحدث"),
                  BottomNavigationBarItem(icon: Icon(Icons.tv), label: "المسلسلات"),
                ],
              ),
      ),
    );
  }
}
