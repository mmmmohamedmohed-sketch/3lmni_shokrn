import '../config/api_config.dart';

class MovieModel {
  final String id;
  final String adp;
  final String name;
  final String image;
  final String cat;
  final String targetUrl;

  MovieModel({
    required this.id,
    required this.adp,
    required this.name,
    required this.image,
    required this.cat,
    required this.targetUrl,
  });

  // تحديد ما إذا كان العنصر هو زر "الانتقال للصفحة التالية" كما في الـ JSON
  bool get isNextPageButton =>
      id.startsWith("cat_") || name.contains("الانتقال للصفحة التالية");

  factory MovieModel.fromJson(Map<String, dynamic> json) {
    final String parsedId = json['id']?.toString().trim() ?? '';
    final String parsedName = json['name']?.toString().trim() ?? 'بدون عنوان';

    // معالجة رابط الصورة وضمان عدم رجوع قيمة فارغة أبداً
    String resolvedImage = ApiConfig.buildFullUrl(json['image']?.toString());
    if (parsedId.startsWith("cat_") && resolvedImage == ApiConfig.defaultPoster) {
      resolvedImage = ApiConfig.nextPagePoster;
    }

    return MovieModel(
      id: parsedId,
      adp: json['adp']?.toString() ?? '2',
      name: parsedName,
      image: resolvedImage,
      cat: json['cat']?.toString() ?? '0',
      targetUrl: ApiConfig.buildItemTargetUrl(parsedId),
    );
  }
}

class PaginationModel {
  final int total;
  final int page;
  final int pages;
  final int limit;

  PaginationModel({
    required this.total,
    required this.page,
    required this.pages,
    required this.limit,
  });

  factory PaginationModel.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return PaginationModel(total: 550, page: 1, pages: 11, limit: 400);
    }
    return PaginationModel(
      total: int.tryParse(json['total']?.toString() ?? '550') ?? 550,
      page: int.tryParse(json['page']?.toString() ?? '1') ?? 1,
      pages: int.tryParse(json['pages']?.toString() ?? '11') ?? 11,
      limit: int.tryParse(json['limit']?.toString() ?? '400') ?? 400,
    );
  }
}

class MoviesResponse {
  final List<MovieModel> movies;
  final PaginationModel pagination;

  MoviesResponse({
    required this.movies,
    required this.pagination,
  });

  factory MoviesResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json['data'] ?? json['items'] ?? json['movies'] ?? [];
    final List<MovieModel> parsedMovies = (rawList is List)
        ? rawList
            .map((item) => MovieModel.fromJson(Map<String, dynamic>.from(item)))
            .toList()
        : [];

    return MoviesResponse(
      movies: parsedMovies,
      pagination: PaginationModel.fromJson(
        json['pagination'] is Map<String, dynamic>
            ? json['pagination']
            : (json['pagination'] is Map
                ? Map<String, dynamic>.from(json['pagination'])
                : null),
      ),
    );
  }
}
