import 'package:flutter/material.dart';
import '../../../core/models/media_models.dart';
import '../../../core/theme/fox_theme.dart';
import '../anime_source.dart';

class AnimeCardWidget extends StatelessWidget {
  final MovieItem anime;
  final VoidCallback onTap;

  const AnimeCardWidget({
    super.key,
    required this.anime,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    anime.poster,
                    fit: BoxFit.cover,
                    headers: const {'Referer': AnimeSource.baseUrl},
                    errorBuilder: (_, __, ___) => Container(
                      color: FoxTheme.surface,
                      child: const Icon(
                        Icons.broken_image_rounded,
                        color: Colors.white24,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: FoxTheme.foxOrange,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        anime.quality,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            anime.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            anime.year,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: FoxTheme.foxOrange,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
