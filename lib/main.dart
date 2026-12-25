import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'core/theme/fox_theme.dart';
import 'features/anime/anime_screen.dart';
import 'features/home/home_screen.dart';
import 'features/movies/movies_engine.dart';
import 'features/movies/movies_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MoviesEngine.instance.init();
  runApp(const FoxMovieApp());
}

class FoxMovieApp extends StatelessWidget {
  const FoxMovieApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fox Movie',
      debugShowCheckedModeBanner: false,
      theme: FoxTheme.darkTheme,
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: FoxRootShell(),
      ),
    );
  }
}

class FoxRootShell extends StatefulWidget {
  const FoxRootShell({super.key});

  @override
  State<FoxRootShell> createState() => _FoxRootShellState();
}

class _FoxRootShellState extends State<FoxRootShell> {
  int _tab = 1; // يبدأ على مكتبة الأفلام مباشرة

  int _resolveStackIndex() {
    if (_tab == 0) return 0; // الرئيسية
    if (_tab == 2) return 2; // الأنمي
    return 1; // الأفلام (وباقي الأقسام المؤقتة)
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FoxTheme.background,
      body: Stack(
        children: [
          SizedBox(
            width: 1,
            height: 1,
            child: WebViewWidget(controller: MoviesEngine.instance.controller),
          ),
          SizedBox(
            width: 1,
            height: 1,
            child: WebViewWidget(
                controller: MoviesEngine.instance.secondaryController),
          ),
          IndexedStack(
            index: _resolveStackIndex(),
            children: [
              HomeScreen(onGoToMovies: () => setState(() => _tab = 1)),
              const MoviesScreen(),
              const AnimeScreen(),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: FoxTheme.surface,
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
          ),
        ),
        child: BottomNavigationBar(
          backgroundColor: FoxTheme.surface,
          selectedItemColor: FoxTheme.foxOrange,
          unselectedItemColor: Colors.white54,
          currentIndex: _tab,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          onTap: (i) => setState(() => _tab = i),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
            BottomNavigationBarItem(
                icon: Icon(Icons.movie_rounded), label: 'الأفلام'),
            BottomNavigationBarItem(
                icon: Icon(Icons.animation_rounded), label: 'الأنمي'),
            BottomNavigationBarItem(
                icon: Icon(Icons.local_fire_department_rounded),
                label: 'الأحدث'),
            BottomNavigationBarItem(
                icon: Icon(Icons.tv_rounded), label: 'المسلسلات'),
            BottomNavigationBarItem(
                icon: Icon(Icons.workspace_premium_rounded), label: 'اشتراك'),
          ],
        ),
      ),
    );
  }
}
