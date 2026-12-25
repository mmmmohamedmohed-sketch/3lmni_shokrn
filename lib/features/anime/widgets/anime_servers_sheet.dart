import 'package:flutter/material.dart';
import '../../../core/models/media_models.dart';
import '../../../core/player/cinema_player_screen.dart';
import '../../../core/theme/fox_theme.dart';
import '../anime_engine.dart';
import '../anime_source.dart';

class AnimeServersSheet extends StatefulWidget {
  final MovieItem anime;
  const AnimeServersSheet({super.key, required this.anime});

  @override
  State<AnimeServersSheet> createState() => _AnimeServersSheetState();
}

class _AnimeServersSheetState extends State<AnimeServersSheet> {
  bool _loading = true;
  List<ServerItem> _servers = [];
  String _story = '';

  @override
  void initState() {
    super.initState();
    _loadServers();
  }

  Future<void> _loadServers() async {
    final data =
        await AnimeEngine.instance.loadDetailsAndServers(widget.anime.url);
    if (!mounted) return;
    setState(() {
      _servers = (data['servers'] as List<ServerItem>?) ?? [];
      _story = (data['story'] as String?) ?? '';
      _loading = false;
    });
  }

  void _playServer(ServerItem srv) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CinemaPlayerScreen(
          title: widget.anime.title,
          serverIndex: srv.index,
          sourceId: AnimeSource.id,
          customUrl: srv.customUrl ?? widget.anime.url,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: FoxTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.anime.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (_story.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _story,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'اختر سيرفر المشاهدة:',
            style: TextStyle(
              color: FoxTheme.foxOrange,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(color: FoxTheme.foxOrange),
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _servers.map((srv) {
                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FoxTheme.foxOrange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(srv.name),
                  onPressed: () => _playServer(srv),
                );
              }).toList(),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
