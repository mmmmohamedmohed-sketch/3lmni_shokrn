import 'package:flutter/material.dart';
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
  final ScrollController _scrollCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();

  int _page = 1;
  bool _loading = true, _loadingMore = false, _searching = false, _isSearchMode = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _scrollCtrl.addListener(() {
      if (!_isSearchMode &&
          !_loadingMore &&
          _scrollCtrl.position.pixels >=
              _scrollCtrl.position.maxScrollExtent - 300) {
        _loadMore();
      }
    });
  }

  String _normalizeTitle(String t) {
    return t
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\u0600-\u06FF]'), '')
        .trim();
  }

  void _mergeUnique(List<MovieItem> incoming) {
    for (final item in incoming) {
      if (_movies.any((m) => m.url == item.url)) continue;

      final normNew = _normalizeTitle(item.title);
      final existingIdx = _movies.indexWhere((m) =>
          _normalizeTitle(m.title) == normNew && normNew.length > 2);

      if (existingIdx != -1) {
        final existing = _movies[existingIdx];
        if (existing.sourceId != item.sourceId &&
            existing.secondaryUrl == null) {
          _movies[existingIdx] = MovieItem(
            title: existing.title,
            poster: existing.poster,
            url: existing.url,
            year: existing.year,
            quality: existing.quality,
            sourceId: existing.sourceId,
            secondaryUrl: item.url,
            secondarySourceId: item.sourceId,
          );
        }
      } else {
        _movies.add(item);
      }
    }
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _page = 1;
      _isSearchMode = false;
      _movies.clear();
    });

    // 1. عرض أفلام كيو فيلم أولاً فوراً دون انتظار
    final list1 = await MoviesEngine.instance.fetchFromQfilm(page: 1);
    if (mounted) {
      _mergeUnique(list1);
      setState(() => _loading = false);
    }

    // 2. جلب أفلام سيما وبس المستقل ودمجها تلقائياً تحتها
    final list2 = await MoviesEngine.instance.fetchFromMycima(page: 1);
    if (!mounted || _isSearchMode) return;
    setState(() => _mergeUnique(list2));
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    _page++;
    final list1 = await MoviesEngine.instance.fetchFromQfilm(page: _page);
    if (mounted) {
      setState(() => _mergeUnique(list1));
    }

    final list2 = await MoviesEngine.instance.fetchFromMycima(page: _page);
    if (mounted) {
      setState(() {
        _mergeUnique(list2);
        _loadingMore = false;
      });
    }
  }

  Future<void> _performSearch(String q) async {
    if (q.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _searching = false;
      _isSearchMode = true;
      _movies.clear();
    });

    final res = await MoviesEngine.instance.searchMovies(
      q,
      onPartialResults: (partial) {
        if (!mounted || !_isSearchMode) return;
        setState(() {
          _mergeUnique(partial);
          _loading = false;
        });
      },
    );

    if (mounted && _isSearchMode) {
      setState(() {
        _mergeUnique(res);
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
                  border: Border.all(
                      color: FoxTheme.foxOrange.withValues(alpha: 0.5)),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  textInputAction: TextInputAction.search,
                  onSubmitted: _performSearch,
                  decoration: const InputDecoration(
                    hintText: 'ابحث في الموقعين معاً...',
                    hintStyle: TextStyle(color: Colors.white54, fontSize: 14),
                    border: InputBorder.none,
                  ),
                ),
              )
            : Row(
                children: [
                  Container(
                    width: 4,
                    height: 22,
                    decoration: BoxDecoration(
                      gradient: FoxTheme.foxGradient,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'مكتبة الأفلام',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20),
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: Icon(
              _searching ? Icons.close_rounded : Icons.search_rounded,
              color: _searching ? FoxTheme.foxOrange : Colors.white,
            ),
            onPressed: () => setState(() {
              if (_searching) _searchCtrl.clear();
              if (_isSearchMode) _loadInitial();
              _searching = !_searching;
            }),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: _loadInitial,
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: FoxTheme.foxOrange))
          : _movies.isEmpty
              ? Center(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: FoxTheme.foxOrange),
                    onPressed: _loadInitial,
                    child: const Text('إعادة التحميل',
                        style: TextStyle(color: Colors.white)),
                  ),
                )
              : GridView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 0.55,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 14,
                  ),
                  itemCount: _movies.length + (_loadingMore ? 3 : 0),
                  itemBuilder: (_, i) {
                    if (i >= _movies.length) {
                      return const Center(
                        child: CircularProgressIndicator(
                            color: FoxTheme.foxOrange, strokeWidth: 2),
                      );
                    }
                    return MovieCardWidget(movie: _movies[i]);
                  },
                ),
    );
  }
}

