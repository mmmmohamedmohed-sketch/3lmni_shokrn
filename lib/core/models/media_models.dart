class MovieItem {
  final String title;
  final String poster;
  final String url;
  final String year;
  final String quality;
  final String sourceId; // 'qfilm' أو 'mycima'
  final String? secondaryUrl; // رابط المصدر الثاني في حال وجود نفس الفيلم في الموقعين
  final String? secondarySourceId;

  MovieItem({
    required this.title,
    required this.poster,
    required this.url,
    this.year = '2026',
    this.quality = 'HD',
    this.sourceId = 'qfilm',
    this.secondaryUrl,
    this.secondarySourceId,
  });
}

class ServerItem {
  final String name;
  final int index;
  final String? customUrl;
  final String? customSourceId;

  ServerItem({
    required this.name,
    required this.index,
    this.customUrl,
    this.customSourceId,
  });
}
