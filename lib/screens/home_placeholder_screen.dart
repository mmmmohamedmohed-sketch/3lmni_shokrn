import 'package:flutter/material.dart';

class HomePlaceholderScreen extends StatelessWidget {
  final VoidCallback onGoToMovies;
  const HomePlaceholderScreen({super.key, required this.onGoToMovies});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.movie_filter, color: Color(0xFFE50914), size: 64),
            const SizedBox(height: 16),
            const Text('مرحباً بك في FOX MOVIE', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('سيتم تصميم الواجهة الرئيسية الخاصة هنا بشكل مستقل بالكامل.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 14)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
              icon: const Icon(Icons.movie, color: Colors.white),
              label: const Text('انتقل لقسم الأفلام الآن', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: onGoToMovies,
            ),
          ],
        ),
      ),
    );
  }
}
