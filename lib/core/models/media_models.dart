class MovieItem {
  final String title;
  final String poster;
  final String url;
  final String year;
  final String quality;
  final String sourceId; // 'qfilm' أو 'elif'

  MovieItem({
    required this.title,
    required this.poster,
    required this.url,
    this.year = '2026',
    this.quality = 'HD',
    this.sourceId = 'qfilm',
  });
}

class ServerItem {
  final String name;
  final int index;

  ServerItem({
    required this.name,
    required this.index,
  });
}
