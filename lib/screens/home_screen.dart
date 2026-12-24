import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../config/api_config.dart';
import '../models/movie_model.dart';
import '../services/api_service.dart';
import 'details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<MovieModel> _displayedMovies = [];
  bool _isLoading = true;
  bool _isSearching = false;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _loadMovies();
  }

  Future<void> _loadMovies() async {
    setState(() => _isLoading = true);
    final response = await _apiService.getMovies(page: _currentPage);
    setState(() {
      _displayedMovies = response.movies;
      _isLoading = false;
    });
  }

  Future<void> _onSearchChanged(String value) async {
    final results = await _apiService.searchMovies(value);
    setState(() {
      _displayedMovies = results;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1014),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16181F),
        elevation: 0,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'ابحث عن اسم الفيلم...',
                  hintStyle: TextStyle(color: Colors.white54),
                  border: InputBorder.none,
                ),
                onChanged: _onSearchChanged,
              )
            : const Row(
                children: [
                  Icon(Icons.local_movies_rounded, color: Color(0xFFE50914), size: 28),
                  SizedBox(width: 8),
                  Text(
                    'Fox Movie',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                    ),
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _loadMovies();
                }
              });
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFE50914)),
            )
          : _displayedMovies.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد أفلام مطابقة لبحثك',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.65,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _displayedMovies.length,
                  itemBuilder: (context, index) {
                    final movie = _displayedMovies[index];
                    return _buildMovieCard(movie);
                  },
                ),
    );
  }

  Widget _buildMovieCard(MovieModel movie) {
    return GestureDetector(
      onTap: () {
        if (movie.isNextPageButton) {
          setState(() {
            _currentPage = _currentPage < 11 ? _currentPage + 1 : 1;
          });
          _loadMovies();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم الانتقال إلى الصفحة $_currentPage'),
              backgroundColor: const Color(0xFFE50914),
              duration: const Duration(seconds: 1),
            ),
          );
          return;
        }

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailsScreen(movie: movie),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D26),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: movie.isNextPageButton
                ? const Color(0xFFE50914)
                : Colors.white10,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: CachedNetworkImage(
                imageUrl: movie.image,
                httpHeaders: ApiConfig.headers,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: const Color(0xFF222632),
                  child: const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFE50914),
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  color: const Color(0xFF222632),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.movie_filter, color: Colors.white38, size: 40),
                      SizedBox(height: 6),
                      Text(
                        'Fox Movie',
                        style: TextStyle(color: Colors.white38, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(10),
              color: const Color(0xFF1A1D26),
              child: Text(
                movie.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: movie.isNextPageButton
                      ? const Color(0xFFE50914)
                      : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

