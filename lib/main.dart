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
  Widget build(BuildContext context) => MaterialApp(
        title: 'Fox Movie',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF0F1014)),
        home: const Directionality(textDirection: TextDirection.rtl, child: MainWebScreen()),
      );
}

class MainWebScreen extends StatefulWidget {
  const MainWebScreen({super.key});
  @override
  State<MainWebScreen> createState() => _MainWebScreenState();
}

class _MainWebScreenState extends State<MainWebScreen> {
  late final WebViewController _ctrl;
  int _idx = 1;
  bool _load = true, _srch = false, _full = false;
  final _sCtrl = TextEditingController();

  static const _host = 'qfilm.tv', _base = 'https://$_host';
  static const _moviesUrl = '$_base/movies';

  @override
  void initState() {
    super.initState();
    _ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0F1014))
      ..setUserAgent('Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36')
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() => _load = true);
          _clean();
        },
        onPageFinished: (_) async {
          await _clean();
          if (mounted) setState(() => _load = false);
        },
        onNavigationRequest: (req) {
          final uri = Uri.tryParse(req.url), u = req.url.toLowerCase();
          if (uri == null) return NavigationDecision.prevent;
          const bad = ['doubleclick', 'adservice', 'popads', 'popcash', 'propellerads', 'forex', 'adsterra', 'onclickads', 'exoclick', 'juicyads', 'trafficjunky'];
          if (bad.any(u.contains)) return NavigationDecision.prevent;
          if (req.isMainFrame && !uri.host.contains(_host)) {
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(_moviesUrl));
  }

  Future<void> _clean() async {
    const js = '''
      (function(){
        window.open = function() { return null; };
        if(!document.getElementById('fx')){
          var s = document.createElement('style'); s.id = 'fx';
          s.innerHTML = `header, nav, footer, .header, .footer, .navbar, #header, #footer, .bottom-nav, .mobile-nav, ul.menu, a[href*="subscribe"], .ads, .ad-box, ins, [id*="ad-"], [class*="ad-"], [class*="popup"] { display: none !important; } body, html { background: #0F1014 !important; padding: 0 !important; margin: 0 !important; } ::-webkit-scrollbar { display: none !important; }`;
          document.head.appendChild(s);
        }
        function killOverlays() {
          document.querySelectorAll('div, a, span').forEach(function(el) {
            if (el.querySelector('video, iframe') || el.tagName === 'VIDEO' || el.tagName === 'IFRAME') return;
            var st = window.getComputedStyle(el);
            var z = parseInt(st.zIndex) || 0;
            if ((st.position === 'fixed' || st.position === 'absolute') && z > 999 && (st.opacity === '0' || st.backgroundColor === 'transparent' || st.backgroundColor === 'rgba(0, 0, 0, 0)')) {
              el.remove();
            }
            if (el.tagName === 'A' && el.target === '_blank') {
              el.removeAttribute('target');
              var h = (el.getAttribute('href') || '').toLowerCase();
              if (h.startsWith('http') && !h.includes('$_host')) {
                el.onclick = function(e) { e.preventDefault(); e.stopPropagation(); return false; };
              }
            }
          });
        }
        killOverlays();
        setInterval(killOverlays, 700);
      })();
    ''';
    try { await _ctrl.runJavaScript(js); } catch (_) {}
  }

  void _tap(int i) {
    setState(() { _idx = i; _srch = false; });
    if (i == 1) _ctrl.loadRequest(Uri.parse(_moviesUrl));
  }

  void _search(String q) {
    if (q.trim().isEmpty) return;
    setState(() => _srch = false);
    _ctrl.loadRequest(Uri.parse('$_base/?s=${Uri.encodeComponent(q.trim())}'));
  }

  void _fullScr() {
    setState(() => _full = !_full);
    SystemChrome.setPreferredOrientations(_full ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight] : [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(_full ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    _sCtrl.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (p, _) async {
        if (p) return;
        if (_full) { _fullScr(); return; }
        await _ctrl.canGoBack() ? await _ctrl.goBack() : SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0F1014),
        appBar: _full ? null : AppBar(
          backgroundColor: const Color(0xFF16181F),
          elevation: 0,
          title: _srch
              ? TextField(controller: _sCtrl, autofocus: true, style: const TextStyle(color: Colors.white), textInputAction: TextInputAction.search, onSubmitted: _search, decoration: const InputDecoration(hintText: 'ابحث عن فيلم...', hintStyle: TextStyle(color: Colors.white54), border: InputBorder.none))
              : const Row(children: [Icon(Icons.movie_filter, color: Color(0xFFE50914)), SizedBox(width: 8), Text('FOX MOVIE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.2))]),
          actions: [
            IconButton(icon: Icon(_srch ? Icons.close : Icons.search, color: Colors.white), onPressed: () => setState(() { if (_srch) _sCtrl.clear(); _srch = !_srch; })),
            IconButton(icon: const Icon(Icons.fullscreen, color: Colors.white70), onPressed: _fullScr),
            IconButton(icon: const Icon(Icons.refresh, color: Colors.white70), onPressed: () => _ctrl.reload()),
          ],
        ),
        body: Stack(children: [
          WebViewWidget(controller: _ctrl),
          if (_load) const LinearProgressIndicator(color: Color(0xFFE50914), backgroundColor: Color(0xFF16181F), minHeight: 3),
          if (_full) Positioned(top: 12, left: 12, child: FloatingActionButton.small(backgroundColor: Colors.black54, onPressed: _fullScr, child: const Icon(Icons.fullscreen_exit, color: Colors.white))),
        ]),
        bottomNavigationBar: _full ? null : BottomNavigationBar(
          backgroundColor: const Color(0xFF16181F),
          selectedItemColor: const Color(0xFFE50914),
          unselectedItemColor: Colors.white60,
          currentIndex: _idx,
          type: BottomNavigationBarType.fixed,
          onTap: _tap,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'الرئيسية'),
            BottomNavigationBarItem(icon: Icon(Icons.movie), label: 'الأفلام'),
            BottomNavigationBarItem(icon: Icon(Icons.whatshot), label: 'الأحدث'),
            BottomNavigationBarItem(icon: Icon(Icons.tv), label: 'المسلسلات'),
            BottomNavigationBarItem(icon: Icon(Icons.star_border), label: 'اشتراك'),
          ],
        ),
      ),
    );
  }
}
