import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'engine/web_bridge.dart';
import 'screens/home_placeholder_screen.dart';
import 'screens/movies_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  WebBridge.instance.init();
  runApp(const FoxMovieApp());
}

class FoxMovieApp extends StatelessWidget {
  const FoxMovieApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Fox Movie',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF0F1014), primaryColor: const Color(0xFFE50914)),
        home: const Directionality(textDirection: TextDirection.rtl, child: RootNavigator()),
      );
}

class RootNavigator extends StatefulWidget {
  const RootNavigator({super.key});
  @override
  State<RootNavigator> createState() => _RootNavigatorState();
}

class _RootNavigatorState extends State<RootNavigator> {
  int _tab = 1; // يبدأ على الأفلام مباشرة

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1014),
      body: Stack(
        children: [
          SizedBox(width: 1, height: 1, child: WebViewWidget(controller: WebBridge.instance.controller)),
          IndexedStack(
            index: _tab == 0 ? 0 : 1,
            children: [
              HomePlaceholderScreen(onGoToMovies: () => setState(() => _tab = 1)),
              const MoviesScreen(),
            ],
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF16181F),
        selectedItemColor: const Color(0xFFE50914),
        unselectedItemColor: Colors.white60,
        currentIndex: _tab,
        type: BottomNavigationBarType.fixed,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'الرئيسية'),
          BottomNavigationBarItem(icon: Icon(Icons.movie), label: 'الأفلام'),
          BottomNavigationBarItem(icon: Icon(Icons.whatshot), label: 'الأحدث'),
          BottomNavigationBarItem(icon: Icon(Icons.tv), label: 'المسلسلات'),
          BottomNavigationBarItem(icon: Icon(Icons.star_border), label: 'اشتراك'),
        ],
      ),
    );
  }
}
