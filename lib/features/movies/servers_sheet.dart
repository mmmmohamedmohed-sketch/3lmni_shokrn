import 'package:flutter/material.dart';
import '../../core/models/media_models.dart';
import '../../core/player/cinema_player_screen.dart';
import '../../core/theme/fox_theme.dart';

void showFoxServersSheet({
  required BuildContext context,
  required MovieItem movie,
  required List<ServerItem> servers,
}) {
  if (servers.isEmpty) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CinemaPlayerScreen(
          movie: movie,
          servers: const [],
          initialServerIndex: -1,
        ),
      ),
    );
    return;
  }

  showModalBottomSheet(
    context: context,
    backgroundColor: FoxTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 14),
            const Text(
              'اختر الجودة أو السيرفر',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: servers.length,
                separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                itemBuilder: (_, i) {
                  final s = servers[i];
                  final isTop = i == 0;
                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: isTop ? FoxTheme.foxGradient : null,
                        color: isTop ? null : FoxTheme.cardColor,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                    ),
                    title: Text(
                      s.name,
                      style: TextStyle(
                        color: isTop ? FoxTheme.foxAmber : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      isTop ? 'أعلى جودة متاحة • موصى به' : 'سيرفر مشاهدة مباشر',
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white38),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CinemaPlayerScreen(
                            movie: movie,
                            servers: servers,
                            initialServerIndex: s.index,
                          ),
                        ),
                      );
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
