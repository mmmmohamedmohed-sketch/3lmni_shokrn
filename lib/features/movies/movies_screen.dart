import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/models/media_models.dart';
import '../../core/theme/fox_theme.dart';
import 'movie_card_widget.dart';
import 'movies_engine.dart';

class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key});
  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  final List<MovieItem> _movies = [];
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();

  int _page = 1;
  bool _loading = true, _loadingMore = false, _searching = false, _isSearchMode = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _scrollCtrl.addListener(() {
      if (!_isSearchMode && !_loadingMore && _scrollCtrl.position.pixels >= _scrollCtrl.position.maxScrollExtent - 350) {
        _loadMore();
      }
    });
  }

  int _appendUnique(List<MovieItem> list) {
    int added = 0;
    for (final item in list) {
      if (!_movies.any((m) => m.url == item.url)) {
        _movies.add(item);
        added++;
      }
    }
    return added;
  }

  Future<void> _loadInitial() async {
    setState(() { _loading = true; _page = 1; _isSearchMode = false; _movies.clear(); });
    final res = await MoviesEngine.instance.fetchMoviesPage(page: 1);
    if (!mounted) return;
    _appendUnique(res);
    setState(() => _loading = false);

    // إذا كان عدد الأفلام قليلاً ولا يملأ الشاشة، اسحب الصفحات التالية تلقائياً
    while (mounted && !_isSearchMode && _movies.length < 15 && _page < 5) {
      _page++;
      final more = await MoviesEngine.instance.fetchMoviesPage(page: _page);
      if (!mounted) return;
      final added = _appendUnique(more);
      setState(() {});
      if (added == 0) break;
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    _page++;
    final res = await MoviesEngine.instance.fetchMoviesPage(page: _page);
    if (mounted) {
      setState(() {
        _appendUnique(res);
        _loadingMore = false;
      });
    }
  }

  Future<void> _performSearch(String q) async {
    if (q.trim().isEmpty) return;
    setState(() { _loading = true; _searching = false; _isSearchMode = true; _movies.clear(); });
    final res = await MoviesEngine.instance.searchMovies(q);
    if (mounted) {
      setState(() {
        _appendUnique(res);
        _loading = false;
      });
    }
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
      backgroundColor: FoxTheme.background,
      appBar: AppBar(
        title: _searching
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: FoxTheme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: FoxTheme.foxOrange.withValues(alpha: 0.5)),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  textInputAction: TextInputAction.search,
                  onSubmitted: _performSearch,
                  decoration: const InputDecoration(hintText: 'ابحث عن اسم الفيلم...', hintStyle: TextStyle(color: Colors.white54, fontSize: 14), border: InputBorder.none),
                ),
              )
            : Row(
                children: [
                  Container(width: 4, height: 22, decoration: BoxDecoration(gradient: FoxTheme.foxGradient, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 10),
                  const Text('مكتبة الأفلام', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                ],
              ),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close : Icons.search_rounded, color: _searching ? FoxTheme.foxOrange : Colors.white),
            onPressed: () => setState(() { if (_searching) { _searchCtrl.clear(); if (_isSearchMode) _loadInitial(); } _searching = !_searching; }),
          ),
          IconButton(icon: const Icon(Icons.refresh_rounded, color: Colors.white70), onPressed: _loadInitial),
        ],
      ),
      body: Stack(
        children: [
          SizedBox(width: 1, height: 1, child: WebViewWidget(controller: MoviesEngine.instance.controller)),
          _loading
              ? const Center(child: CircularProgressIndicator(color: FoxTheme.foxOrange))
              : _movies.isEmpty
                  ? Center(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: FoxTheme.foxOrange),
                        onPressed: _loadInitial,
                        child: const Text('إعادة التحميل', style: TextStyle(color: Colors.white)),
                      ),
                    )
                  : GridView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.55, crossAxisSpacing: 10, mainAxisSpacing: 14),
                      itemCount: _movies.length + (_loadingMore ? 3 : 0),
                      itemBuilder: (_, i) {
                        if (i >= _movies.length) return const Center(child: CircularProgressIndicator(color: FoxTheme.foxOrange, strokeWidth: 2));
                        return MovieCardWidget(movie: _movies[i]);
                      },
                    ),
        ],
      ),
    );
  }
}

