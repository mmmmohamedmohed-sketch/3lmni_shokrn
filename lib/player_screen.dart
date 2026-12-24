import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'hidden_scraper.dart';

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
  late int _currentServerIdx;
  bool _showControls = true;
  bool _isLocked = false;
  bool _isIsolating = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _currentServerIdx = widget.initialServerIndex;
    _enterLandscape();
    _activateServer(_currentServerIdx);
  }

  void _enterLandscape() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _exitLandscape() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<void> _activateServer(int index) async {
    setState(() {
      _currentServerIdx = index;
      _isIsolating = true;
    });
    await HiddenScraperService.instance.selectServerAndIsolatePlayer(index);
    await Future.delayed(const Duration(milliseconds: 1600));
    if (mounted) {
      setState(() => _isIsolating = false);
      _startHideTimer();
    }
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && !_isLocked) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    if (_isLocked) return;
    setState(() => _showControls = !_showControls);
    if (_showControls) _startHideTimer();
  }

  void _showServersModal() {
    _hideTimer?.cancel();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF16181F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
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
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: widget.servers.length,
                  itemBuilder: (_, i) {
                    final srv = widget.servers[i];
                    final isSelected = srv.index == _currentServerIdx;
                    return ListTile(
                      leading: Icon(
                        Icons.play_circle_fill,
                        color: isSelected ? const Color(0xFFE50914) : Colors.white54,
                      ),
                      title: Text(
                        srv.name,
                        style: TextStyle(
                          color: isSelected ? const Color(0xFFE50914) : Colors.white,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check, color: Color(0xFFE50914))
                          : null,
                      onTap: () {
                        Navigator.pop(context);
                        _activateServer(srv.index);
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
    _hideTimer?.cancel();
    _exitLandscape();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // المشغل المعزول من المحرك المخفي
          Positioned.fill(
            child: WebViewWidget(controller: HiddenScraperService.instance.controller),
          ),

          // طبقة لمس لإظهار/إخفاء شريط الأدوات
          if (!_isLocked)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _toggleControls,
              ),
            ),

          // شاشة تحميل أنيقة أثناء عزل الفيديو
          if (_isIsolating)
            Container(
              color: const Color(0xFF0F1014),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Color(0xFFE50914)),
                    SizedBox(height: 14),
                    Text(
                      'جاري تجهيز المشغل السينمائي...',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),

          // زر فك القفل إذا كانت الشاشة مقفلة
          if (_isLocked)
            Positioned(
              bottom: 20,
              right: 20,
              child: FloatingActionButton.small(
                backgroundColor: Colors.black87,
                onPressed: () {
                  setState(() {
                    _isLocked = false;
                    _showControls = true;
                  });
                  _startHideTimer();
                },
                child: const Icon(Icons.lock_open, color: Color(0xFFE50914)),
              ),
            ),

          // شريط الأدوات الاحترافي العلوي (نفس فكرة تطبيقات IPTV)
          if (_showControls && !_isLocked && !_isIsolating)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.movie.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (widget.servers.isNotEmpty)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFFE50914).withValues(alpha: 0.85),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                          icon: const Icon(Icons.high_quality, size: 18),
                          label: const Text('السيرفرات / الجودة'),
                          onPressed: _showServersModal,
                        ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.lock_outline, color: Colors.white),
                        tooltip: 'قفل الشاشة',
                        onPressed: () {
                          setState(() {
                            _isLocked = true;
                            _showControls = false;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
