import '../config/api_config.dart';
import '../models/movie_model.dart';

class ApiService {
  // قائمة البيانات الحقيقية المستخرجة من رسالتك مدمجة مباشرة في الكود
  static final List<Map<String, dynamic>> _embeddedMoviesData = [
    {
      "id": "sub_L2ZpbG0vJUQ5JTg1JUQ4JUIzJUQ5JTg0JUQ4JUIzJUQ5JTg0LSVEOSU4MSVEOSU4QSVEOSU4NCVEOSU4NS0yLSVEOCVCOSVEOSU4NCVEOSU4QS0lRDglQTclRDklODQlRDglQjclRDglQjElRDklOEElRDklODItMTk4NA==",
      "adp": "2",
      "name": "فيلم 2 علي الطريق ( 1984 )",
      "image": ApiConfig.egyDeadDomain + "/photos/shares/elcinema/1008525.webp",
      "cat": "0"
    },
    {
      "id": "sub_L2ZpbG0vJUQ5JTg1JUQ4JUIzJUQ5JTg0JUQ4JUIzJUQ5JTg0LSVEOSU4MSVEOSU4QSVEOSU4NCVEOSU4NS0lRDglQTclRDklODYlRDglQUElRDglQUUlRDglQTglRDklODglRDglQTctJUQ4JUE3JUQ5JTg0JUQ4JUFGJUQ5JTgzJUQ4JUFBJUQ5JTg4JUQ4JUIxLSVEOCVCMyVEOSU4NCVEOSU4QSVEOSU4NSVEOCVBNyVEOSU4Ni0lRDglQjklRDglQTglRDglQUYlRDglQTclRDklODQlRDglQTglRDglQTclRDglQjMlRDglQjctMTk4MQ==",
      "adp": "2",
      "name": "فيلم انتخبوا الدكتور سليمان عبدالباسط ( 1981 )",
      "image": ApiConfig.egyDeadDomain + "/photos/shares/elcinema/1082595.webp",
      "cat": "0"
    },
    {
      "id": "sub_L2ZpbG0vJUQ5JTg1JUQ4JUIzJUQ5JTg0JUQ4JUIzJUQ5JTg0LSVEOSU4MSVEOSU4QSVEOSU4NCVEOSU4NS0lRDglQTclRDklODQlRDklODUlRDglQUElRDglQjMlRDklODglRDklODQtMTk4Mw==",
      "adp": "2",
      "name": "فيلم المتسول ( 1983 )",
      "image": ApiConfig.egyDeadDomain + "/photos/shares/elcinema/1009367.webp",
      "cat": "0"
    },
    {
      "id": "sub_L2ZpbG0vJUQ5JTg1JUQ4JUIzJUQ5JTg0JUQ4JUIzJUQ5JTg0LSVEOSU4MSVEOSU4QSVEOSU4NCVEOSU4NS0lRDglQTclRDklODQlRDklODElRDglQUMlRDglQjEtMTk5Ng==",
      "adp": "2",
      "name": "فيلم الفجر ( 1996 )",
      "image": ApiConfig.egyDeadDomain + "/photos/shares/elcinema/1010731.webp",
      "cat": "0"
    },
    {
      "id": "cat_L2NhdGVnb3J5L2FyYWJpYy1tb3ZpZXM=",
      "adp": "2",
      "name": "الانتقال للصفحة التالية ⬅️ (2)",
      "image": ApiConfig.placeholderDomain + "/250x250.png?text=Next",
      "cat": "0"
    }
  ];

  // جلب قائمة الأفلام
  Future<MoviesResponse> getMovies({int page = 1}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final List<MovieModel> list = _embeddedMoviesData
        .map((item) => MovieModel.fromJson(item))
        .toList();

    return MoviesResponse(
      movies: list,
      pagination: PaginationModel(
        total: 550,
        page: page,
        pages: 11,
        limit: 400,
      ),
    );
  }

  // البحث داخل الأفلام بالاسم
  Future<List<MovieModel>> searchMovies(String query) async {
    final cleanQuery = query.trim().toLowerCase();
    final all = await getMovies();
    if (cleanQuery.isEmpty) {
      return all.movies;
    }
    return all.movies
        .where((movie) =>
            !movie.isNextPageButton &&
            movie.name.toLowerCase().contains(cleanQuery))
        .toList();
  }
}

