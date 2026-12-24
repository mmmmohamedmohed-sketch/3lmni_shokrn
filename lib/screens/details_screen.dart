import 'package:flutter/material.dart';
import '../config/selectors.dart';
import '../engine/web_bridge.dart';
import '../models/media_models.dart';
import 'player_screen.dart';

class MovieDetailsScreen extends StatefulWidget {
  final MovieItem movie;
  const MovieDetailsScreen({super.key, required this.movie});
  @override
  State<MovieDetailsScreen> createState() => _MovieDetailsScreenState();
}

class _MovieDetailsScreenState extends State<MovieDetailsScreen> {
  bool _loading = true;
  List<ServerItem> _servers = [];
  String _story = '';

  @override
  void initState() {
    super.initState();
    _initDetails();
  }

  Future<void> _initDetails() async {
    final res = await WebBridge.instance.loadDetailsAndServers(widget.movie.url);
    if (mounted) {
      final list = res['servers'] as List<ServerItem>;
      // وضع جودة 1080p في أول القائمة تلقائياً
      list.sort((a, b) => a.name.toLowerCase().contains('1080') ? -1 : 1);
      setState(() {
        _servers = list;
        _story = res['story'] as String;
        _loading = false;
      });
    }
  }

  void _chooseServer() {
    if (_servers.isEmpty) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => CinemaPlayerScreen(movie: widget.movie, servers: const [], initialServerIndex: -1)));
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF16181F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('اختر الجودة أو السيرفر', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _servers.length,
                  separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                  itemBuilder: (_, i) {
                    final s = _servers[i];
                    return ListTile(
                      leading: const CircleAvatar(backgroundColor: Color(0xFFE50914), child: Icon(Icons.play_arrow, color: Colors.white)),
                      title: Text(s.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => CinemaPlayerScreen(movie: widget.movie, servers: _servers, initialServerIndex: s.index)));
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1014),
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: Text(widget.movie.title, style: const TextStyle(fontSize: 16))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(widget.movie.poster, width: 120, height: 175, fit: BoxFit.cover, headers: const {'Referer': SiteConfig.baseUrl}),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.movie.title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Row(children: [
                        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFE50914), borderRadius: BorderRadius.circular(6)), child: Text(widget.movie.quality, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                        const SizedBox(width: 8),
                        Text(widget.movie.year, style: const TextStyle(color: Colors.white70)),
                      ]),
                      const SizedBox(height: 12),
                      Text(_story.isEmpty ? 'جاري جلب التفاصيل...' : _story, maxLines: 5, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                icon: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.play_arrow, size: 28, color: Colors.white),
                label: Text(_loading ? 'جاري تجهيز الجودات...' : 'مشاهدة الآن', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                onPressed: _loading ? null : _chooseServer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
