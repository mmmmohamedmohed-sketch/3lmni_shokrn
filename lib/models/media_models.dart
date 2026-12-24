class MovieItem {
  final String title;
  final String poster;
  final String url;
  final String year;
  final String quality;

  MovieItem({
    required this.title,
    required this.poster,
    required this.url,
    this.year = '2026',
    this.quality = '1080P',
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
