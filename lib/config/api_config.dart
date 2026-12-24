import 'dart:convert';

class ApiConfig {
  // الدومينات الأساسية
  static const String egyDeadDomain = "https://egydead1.net";
  static const String placeholderDomain = "https://placeholder.com";

  // مسارات الصور
  static const String sharesBasePath = "$egyDeadDomain/photos/shares/elcinema/";
  static const String defaultPoster = "$placeholderDomain/250x250.png?text=FoxMovie";
  static const String nextPagePoster = "$placeholderDomain/250x250.png?text=Next";

  // الترويسات (Headers) لتحميل الصور والبيانات بدون حظر من السيرفر
  static Map<String, String> get headers => {
        "Accept": "*/*",
        "User-Agent":
            "Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36",
        "Referer": "$egyDeadDomain/",
      };

  // دالة تضمن اكتمال أي رابط قادم من الـ JSON
  static String buildFullUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      return defaultPoster;
    }

    String clean = rawUrl.trim();

    if (clean.contains("egydead1.net")) {
      String pathPart = clean.split("egydead1.net").last;
      if (pathPart.isEmpty || pathPart == "/") {
        return defaultPoster;
      }
      return egyDeadDomain + (pathPart.startsWith("/") ? pathPart : "/$pathPart");
    }

    if (clean.contains("placeholder.com")) {
      String pathPart = clean.split("placeholder.com").last;
      if (pathPart.isEmpty || pathPart == "/") {
        return nextPagePoster;
      }
      return placeholderDomain + (pathPart.startsWith("/") ? pathPart : "/$pathPart");
    }

    if (!clean.startsWith("http://") && !clean.startsWith("https://")) {
      return egyDeadDomain + (clean.startsWith("/") ? clean : "/$clean");
    }

    return clean;
  }

  // دالة فك تشفير الـ id وبناء رابط صفحة الفيلم الصحيح
  static String buildItemTargetUrl(String itemId) {
    String cleanId = itemId.trim();
    if (cleanId.isEmpty) {
      return "$egyDeadDomain/";
    }

    // إزالة البادئة sub_ أو cat_ قبل فك التشفير
    if (cleanId.startsWith("sub_")) {
      cleanId = cleanId.substring(4);
    } else if (cleanId.startsWith("cat_")) {
      cleanId = cleanId.substring(4);
    }

    try {
      // ضبط طول نص Base64 بإضافة علامات = الناقصة إن وجدت
      int remainder = cleanId.length % 4;
      if (remainder > 0) {
        cleanId += '=' * (4 - remainder);
      }

      // فك تشفير Base64 وفك ترميز الروابط العربية
      String decodedPath = utf8.decode(base64Decode(cleanId));
      decodedPath = Uri.decodeFull(decodedPath).trim();

      if (decodedPath.startsWith("http://") || decodedPath.startsWith("https://")) {
        return decodedPath;
      }

      if (decodedPath.isNotEmpty) {
        return egyDeadDomain + (decodedPath.startsWith("/") ? decodedPath : "/$decodedPath");
      }
    } catch (e) {
      // في حال كان الـ id نصاً عادياً غير مشفر
    }

    return "$egyDeadDomain/?id=${Uri.encodeComponent(itemId.trim())}";
  }
}
