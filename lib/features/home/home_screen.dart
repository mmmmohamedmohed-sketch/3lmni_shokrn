import 'package:flutter/material.dart';
import '../../core/theme/fox_theme.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onGoToMovies;
  const HomeScreen({super.key, required this.onGoToMovies});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FoxTheme.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: FoxTheme.foxGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.local_fire_department, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 10),
            const Text(
              'FOX MOVIE',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
                fontSize: 20,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: FoxTheme.foxGradient,
                  boxShadow: [
                    BoxShadow(
                      color: FoxTheme.foxOrange.withValues(alpha: 0.35),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 54),
              ),
              const SizedBox(height: 22),
              const Text(
                'عالم السينما بين يديك',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'هذه الواجهة مستقلة تماماً ومجهزة لبناء السلايدر والأقسام الخاصة بك دون التأثير على مكتبة الأفلام.',
                textAlign: TextAlign.center,
                style: TextStyle(color: FoxTheme.textSecondary, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 28),
              Container(
                decoration: BoxDecoration(
                  gradient: FoxTheme.foxGradient,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: FoxTheme.foxOrange.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.movie_outlined, color: Colors.white),
                  label: const Text(
                    'استكشف مكتبة الأفلام',
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  onPressed: onGoToMovies,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
