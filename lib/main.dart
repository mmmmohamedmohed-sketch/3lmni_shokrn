import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'hidden_scraper.dart';
import 'movie_card.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  HiddenScraperService.instance.init();
  runApp(const FoxMovieApp());
}

class FoxMovieApp extends StatelessWidget {
  const FoxMovieApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Fox Movie',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF0F1014), primaryColor: const Color(0xFFE50914)),
        home: const Directionality(textDirection: TextDirection.rtl, child: MainAppShell()),
      );
}

class MainAppShell extends StatefulWidget {
  const MainAppShell({super.key});
  @override
  State<MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends State<MainAppShell> {
  int _nav = 1, _chip = 0;
  bool _load = true, _srch = false;
  List<MovieItem> _movies = [];
  final _sCtrl = TextEditingController();

  final _chips = [
    {'l': 'الكل', 'u': HiddenScraperService.moviesUrl},
    {'l': 'أجنبي', 'u': '${HiddenScraperService.moviesUrl}?category=foreign'},
    {'l': 'عربي', 'u': '${HiddenScraperService.moviesUrl}?category=arabic'},
    {'l': 'هندي', 'u': '${HiddenScraperService.moviesUrl}?category=indian'},
    {'l': 'أنيميشن', 'u': '${HiddenScraperService.moviesUrl}?category=animation'},
  ];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch({String? url}) async {
    setState(() => _load = true);
    final res = await HiddenScraperService.instance.fetchMovies(customUrl: url);
    if (mounted) setState(() { _movies = res; _load = false; });
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) return;
    setState(() { _load = true; _srch = false; });
    final res = await HiddenScraperService.instance.searchMovies(q);
    if (mounted) setState(() { _movies = res; _load = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1014),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1014),
        elevation: 0,
        title: _srch
            ? TextField(controller: _sCtrl, autofocus: true, style: const TextStyle(color: Colors.white), textInputAction: TextInputAction.search, onSubmitted: _search, decoration: const InputDecoration(hintText: 'ابحث عن فيلم...', hintStyle: TextStyle(color: Colors.white54), border: InputBorder.none))
            : const Row(children: [Icon(Icons.movie_filter, color: Color(0xFFE50914), size: 26), SizedBox(width: 8), Text('الأفلام', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))]),
        actions: [
          IconButton(icon: Icon(_srch ? Icons.close : Icons.search, color: Colors.white), onPressed: () => setState(() { if (_srch) _sCtrl.clear(); _srch = !_srch; })),
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white70), onPressed: () => _fetch(url: _chips[_chip]['u'])),
        ],
      ),
      body: Stack(
        children: [
          SizedBox(width: 1, height: 1, child: WebViewWidget(controller: HiddenScraperService.instance.controller)),
          Column(
            children: [
              SizedBox(
                height: 44,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemCount: _chips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ChoiceChip(
                    label: Text(_chips[i]['l']!),
                    selected: _chip == i,
                    selectedColor: const Color(0xFFE50914),
                    backgroundColor: const Color(0xFF1A1C24),
                    labelStyle: TextStyle(color: _chip == i ? Colors.white : Colors.white70, fontWeight: FontWeight.bold),
                    onSelected: (_) { setState(() => _chip = i); _fetch(url: _chips[i]['u']); },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _load
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFFE50914)))
                    : _movies.isEmpty
                        ? Center(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914)), onPressed: () => _fetch(), child: const Text('إعادة المحاولة')))
                        : GridView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.56, crossAxisSpacing: 8, mainAxisSpacing: 12),
                            itemCount: _movies.length,
                            itemBuilder: (_, i) => MovieGridCard(movie: _movies[i]),
                          ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF16181F),
        selectedItemColor: const Color(0xFFE50914),
        unselectedItemColor: Colors.white60,
        currentIndex: _nav,
        type: BottomNavigationBarType.fixed,
        onTap: (i) { setState(() => _nav = i); if (i == 1) _fetch(); },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.movie), label: 'الأفلام'),
          BottomNavigationBarItem(icon: Icon(Icons.whatshot), label: 'الأحدث'),
          BottomNavigationBarItem(icon: Icon(Icons.tv), label: 'المسلسلات'),
          BottomNavigationBarItem(icon: Icon(Icons.star_border), label: 'اشتراك'),
        ],
      ),
    );
  }
}
