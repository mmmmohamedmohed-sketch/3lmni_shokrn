import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../engine/web_bridge.dart';
import '../models/media_models.dart';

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
  late int _currentIdx;
  bool _isolating = true;

  @override
  void initState() {
    super.initState();
    _currentIdx = widget.initialServerIndex;
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _switchQuality(_currentIdx);
  }

  Future<void> _switchQuality(int idx) async {
    setState(() { _currentIdx = idx; _isolating = true; });
    await WebBridge.instance.activateQualityAndIsolate(idx);
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) setState(() => _isolating = false);
  }

  void _openQualityPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF16181F),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: widget.servers.length,
          itemBuilder: (_, i) {
            final s = widget.servers[i];
            final active = s.index == _currentIdx;
            return ListTile(
              leading: Icon(Icons.high_quality, color: active ? const Color(0xFFE50914) : Colors.white60),
              title: Text(s.name, style: TextStyle(color: active ? const Color(0xFFE50914) : Colors.white)),
              onTap: () { Navigator.pop(context); _switchQuality(s.index); },
            );
          },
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
          // المشغل بدون أي طبقة تمنع اللمس في المنتصف حتى يعمل زر التشغيل فوراً
          Positioned.fill(child: WebViewWidget(controller: WebBridge.instance.controller)),

          if (_isolating)
            Container(
              color: const Color(0xFF0F1014),
              child: const Center(child: CircularProgressIndicator(color: Color(0xFFE50914))),
            ),

          // شريط علوي مدمج فقط للرجوع وتغيير الجودة دون حجب منتصف الفيديو
          if (!_isolating)
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(widget.movie.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 4, color: Colors.black)])),
                    ),
                    if (widget.servers.isNotEmpty)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE50914)),
                        icon: const Icon(Icons.tune, size: 16, color: Colors.white),
                        label: const Text('الجودة / السيرفر', style: TextStyle(color: Colors.white, fontSize: 12)),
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
