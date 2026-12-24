import 'package:flutter/material.dart';
import '../config/selectors.dart';
import '../engine/web_bridge.dart';
import '../models/media_models.dart';
import 'details_screen.dart';

class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key});
  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  final List<MovieItem> _movies = [];
  final ScrollController _scrollCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();

  int _page = 1;
  int _chip = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _searching = false;
  bool _isSearchMode = false;

  final _chips = [
    {'l': 'الكل', 'c': ''},
    {'l': 'أجنبي', 'c': 'foreign'},
    {'l': 'عربي', 'c': 'arabic'},
    {'l': 'هندي', 'c': 'indian'},
    {'l': 'أنيميشن', 'c': 'animation'},
  ];

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _scrollCtrl.addListener(() {
      if (!_isSearchMode && !_loadingMore && _scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 300) {
        _loadMore();
      }
    });
  }

  Future<void> _loadInitial() async {
    setState(() { _loading = true; _page = 1; _isSearchMode = false; _movies.clear(); });
    final res = await WebBridge.instance.fetchMoviesPage(page: 1, category: _chips[_chip]['c']);
    if (mounted) setState(() { _movies.addAll(res); _loading = false; });
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    _page++;
    final res = await WebBridge.instance.fetchMoviesPage(page: _page, category: _chips[_chip]['c']);
    if (mounted) setState(() { _movies.addAll(res); _loadingMore = false; });
  }

  Future<void> _performSiteSearch(String q) async {
    if (q.trim().isEmpty) return;
    setState(() { _loading = true; _searching = false; _isSearchMode = true; _movies.clear(); });
    final res = await WebBridge.instance.searchInSite(q);
    if (mounted) setState(() { _movies.addAll(res); _loading = false; });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1014),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1014),
        elevation: 0,
        title: _searching
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                textInputAction: TextInputAction.search,
                onSubmitted: _performSiteSearch,
                decoration: const InputDecoration(hintText: 'ابحث في الموقع مباشرة...', hintStyle: TextStyle(color: Colors.white54), border: InputBorder.none),
              )
            : const Row(children: [Icon(Icons.movie, color: Color(0xFFE50914)), SizedBox(width: 8), Text('الأفلام', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20))]),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search, color: Colors.white),
            onPressed: () => setState(() { if (_searching) { _searchCtrl.clear(); if (_isSearchMode) _loadInitial(); } _searching = !_searching; }),
          ),
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white70), onPressed: _loadInitial),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 42,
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
                onSelected: (_) { setState(() => _chip = i); _loadInitial(); },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFE50914)))
                : GridView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.56, crossAxisSpacing: 8, mainAxisSpacing: 12),
                    itemCount: _movies.length + (_loadingMore ? 3 : 0),
                    itemBuilder: (_, i) {
                      if (i >= _movies.length) return const Center(child: CircularProgressIndicator(color: Color(0xFFE50914), strokeWidth: 2));
                      final m = _movies[i];
                      return GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Directionality(textDirection: TextDirection.rtl, child: MovieDetailsScreen(movie: m)))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.network(m.poster, fit: BoxFit.cover, headers: const {'Referer': SiteConfig.baseUrl}, errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1A1C24), child: const Icon(Icons.movie, color: Colors.white38))),
                                    Positioned(top: 6, right: 6, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFE50914), borderRadius: BorderRadius.circular(4)), child: Text(m.quality, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)))),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                            Text(m.year, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 10)),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
