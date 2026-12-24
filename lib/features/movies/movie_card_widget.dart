import 'package:flutter/material.dart';
import '../../core/models/media_models.dart';
import '../../core/theme/fox_theme.dart';
import 'movie_details_screen.dart';
import 'movies_engine.dart';

class MovieCardWidget extends StatelessWidget {
  final MovieItem movie;
  const MovieCardWidget({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    final refererUrl = movie.sourceId == 'mycima' ? MoviesEngine.baseUrl2 : MoviesEngine.baseUrl1;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Directionality(
            textDirection: TextDirection.rtl,
            child: MovieDetailsScreen(movie: movie),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      movie.poster,
                      fit: BoxFit.cover,
                      headers: {'Referer': refererUrl},
                      errorBuilder: (_, __, ___) => Container(
                        color: FoxTheme.cardColor,
                        child: const Icon(Icons.movie, color: Colors.white38, size: 32),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      height: 36,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Colors.black87, Colors.transparent],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: FoxTheme.foxGradient,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          movie.secondaryUrl != null ? '2 مصادر' : movie.quality,
                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            movie.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            movie.year,
            textAlign: TextAlign.center,
            style: const TextStyle(color: FoxTheme.foxAmber, fontSize: 10, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

