import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../features/anime/anime_source.dart';
import '../../features/movies/movies_engine.dart';
import '../models/media_models.dart';
import '../theme/fox_theme.dart';

class CinemaPlayerScreen extends StatefulWidget {
  final MovieItem movie;
  final List<ServerItem> servers;
  final int initialServerIndex;

  const CinemaPlayerScreen({
    super.key,
    required this.movie,
    required this.servers,
    required this.initialServerIndex,
  });

  @override
  State<CinemaPlayerScreen> createState() => _CinemaPlayerScreenState();
}

class _CinemaPlayerScreenState extends State<CinemaPlayerScreen> {
  late int _currentListPos;
  bool _isolating = true;

  @override
  void initState() {
    super.initState();
    _currentListPos =
        widget.servers.indexWhere((s) => s.index == widget.initialServerIndex);
    if (_currentListPos == -1) _currentListPos = 0;

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _activateCurrent();
  }

  String get _activeSourceId {
    if (widget.servers.isNotEmpty) {
      return widget.servers[_currentListPos].customSourceId ??
          widget.movie.sourceId;
    }
    return widget.movie.sourceId;
  }

  WebViewController get _activeController {
    if (_activeSourceId == AnimeSource.id) {
      return MoviesEngine.instance.secondaryController;
    }
    return MoviesEngine.instance.controller;
  }

  Future<void> _activateCurrent() async {
    setState(() => _isolating = true);

    if (widget.servers.isNotEmpty) {
      final srv = widget.servers[_currentListPos];
      await MoviesEngine.instance.activateQualityAndIsolate(
        srv.index,
        sourceId: srv.customSourceId ?? widget.movie.sourceId,
        customUrl: srv.customUrl != widget.movie.url ? srv.customUrl : null,
      );
    } else {
      await MoviesEngine.instance.activateQualityAndIsolate(
        widget.initialServerIndex,
        sourceId: widget.movie.sourceId,
      );
    }

    await Future.delayed(const Duration(milliseconds: 1200));
    if (mounted) {
      setState(() => _isolating = false);
    }
  }

  void _openQualityPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: FoxTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'اختر الجودة أو السيرفر',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.servers.length,
                  separatorBuilder: (_, __) =>
                      const Divider(color: Colors.white12),
                  itemBuilder: (_, i) {
                    final s = widget.servers[i];
                    final active = i == _currentListPos;
                    return ListTile(
                      leading: Icon(
                        Icons.high_quality,
                        color: active ? FoxTheme.foxOrange : Colors.white60,
                      ),
                      title: Text(
                        s.name,
                        style: TextStyle(
                          color: active ? FoxTheme.foxOrange : Colors.white,
                          fontWeight:
                              active ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: active
                          ? const Icon(Icons.check_circle,
                              color: FoxTheme.foxOrange)
                          : null,
                      onTap: () {
                        Navigator.pop(context);
                        setState(() => _currentListPos = i);
                        _activateCurrent();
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
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: WebViewWidget(controller: _activeController),
          ),
          if (_isolating)
            Container(
              color: FoxTheme.background,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: FoxTheme.foxOrange),
                    SizedBox(height: 12),
                    Text(
                      'جاري تجهيز المشغل...',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          if (!_isolating)
            Positioned(
              top: 10,
              left: 14,
              right: 14,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.movie.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                        ),
                      ),
                    ),
                    if (widget.servers.isNotEmpty)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: FoxTheme.foxOrange,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.tune,
                            size: 16, color: Colors.white),
                        label: const Text(
                          'الجودات والسيرفرات',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: _openQualityPicker,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
