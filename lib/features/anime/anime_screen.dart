import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/models/media_models.dart';
import '../../core/theme/fox_theme.dart';
import 'anime_engine.dart';
import 'widgets/anime_card_widget.dart';
import 'widgets/anime_servers_sheet.dart';

class AnimeScreen extends StatefulWidget {
  const AnimeScreen({super.key});

  @override
  State<AnimeScreen> createState() => _AnimeScreenState();
}

class _AnimeScreenState extends State<AnimeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  List<MovieItem> _animeList = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _searching = false;
  int _page = 1;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadInitial();
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels >=
              _scrollCtrl.position.maxScrollExtent - 350 &&
          !_loadingMore &&
          !_searching) {
        _loadMore();
      }
    });
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _page = 1;
    });
    final items = await AnimeEngine.instance.fetchAnime(page: 1);
    if (!mounted) return;
    setState(() {
      _animeList = items;
      _loading = false;
    });
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    _page++;
    final more = await AnimeEngine.instance.fetchAnime(page: _page);
    if (!mounted) return;
    setState(() {
      _animeList.addAll(more);
      _loadingMore = false;
    });
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    if (val.trim().isEmpty) {
      setState(() => _searching = false);
      _loadInitial();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      setState(() {
        _searching = true;
        _loading = true;
      });
      final results = await AnimeEngine.instance.searchAnime(val);
      if (!mounted) return;
      setState(() {
        _animeList = results;
        _loading = false;
      });
    });
  }

  void _openAnime(MovieItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AnimeServersSheet(anime: item),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FoxTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 22,
                    decoration: BoxDecoration(
                      color: FoxTheme.foxOrange,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'مكتبة الأنمي',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                    onPressed: _loadInitial,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _onSearchChanged,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'ابحث في الأنمي...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon:
                      const Icon(Icons.search_rounded, color: FoxTheme.foxOrange),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, color: Colors.white54),
                          onPressed: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: FoxTheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: FoxTheme.foxOrange),
                    )
                  : _animeList.isEmpty
                      ? const Center(
                          child: Text(
                            'لا توجد نتائج أنمي حالياً',
                            style: TextStyle(color: Colors.white54),
                          ),
                        )
                      : GridView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.all(14),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.56,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: _animeList.length,
                          itemBuilder: (_, i) => AnimeCardWidget(
                            anime: _animeList[i],
                            onTap: () => _openAnime(_animeList[i]),
                          ),
                        ),
            ),
            if (_loadingMore)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: CircularProgressIndicator(color: FoxTheme.foxOrange),
              ),
          ],
        ),
      ),
    );
  }
}
