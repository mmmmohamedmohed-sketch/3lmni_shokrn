import 'package:flutter/material.dart';
import '../../core/models/media_models.dart';
import '../../core/theme/fox_theme.dart';
import 'movies_engine.dart';
import 'servers_sheet.dart';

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
    final res = await MoviesEngine.instance.loadDetailsAndServers(
      widget.movie.url,
      sourceId: widget.movie.sourceId,
      secondaryUrl: widget.movie.secondaryUrl,
      secondarySourceId: widget.movie.secondarySourceId,
    );
    if (mounted) {
      setState(() {
        _servers = res['servers'] as List<ServerItem>;
        _story = res['story'] as String;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final refererUrl = widget.movie.sourceId == 'mycima' ? MoviesEngine.baseUrl2 : MoviesEngine.baseUrl1;

    return Scaffold(
      backgroundColor: FoxTheme.background,
      appBar: AppBar(
        title: Text(widget.movie.title, style: const TextStyle(fontSize: 16)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: FoxTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      widget.movie.poster,
                      width: 115,
                      height: 170,
                      fit: BoxFit.cover,
                      headers: {'Referer': refererUrl},
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.movie.title,
                          style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(gradient: FoxTheme.foxGradient, borderRadius: BorderRadius.circular(6)),
                              child: Text(widget.movie.quality, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                            ),
                            const SizedBox(width: 10),
                            Text(widget.movie.year, style: const TextStyle(color: FoxTheme.foxAmber, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _story.isEmpty ? 'جاري جلب قصة الفيلم...' : _story,
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: FoxTheme.textSecondary, fontSize: 13, height: 1.45),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Container(
              height: 54,
              decoration: BoxDecoration(
                gradient: _loading ? null : FoxTheme.foxGradient,
                color: _loading ? FoxTheme.cardColor : null,
                borderRadius: BorderRadius.circular(14),
                boxShadow: _loading
                    ? []
                    : [BoxShadow(color: FoxTheme.foxOrange.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 5))],
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: _loading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: FoxTheme.foxOrange, strokeWidth: 2))
                    : const Icon(Icons.play_arrow_rounded, size: 30, color: Colors.white),
                label: Text(
                  _loading ? 'جاري تجهيز الجودات...' : 'مشاهدة الآن',
                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                ),
                onPressed: _loading
                    ? null
                    : () => showFoxServersSheet(context: context, movie: widget.movie, servers: _servers),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
