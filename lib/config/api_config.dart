class ApiConfig {
  // الدومينات الأساسية المستخرجة من بياناتك
  static const String egyDeadDomain = "https://egydead1.net";
  static const String placeholderDomain = "https://placeholder.com";

  // مسارات الصور مدمجة صراحة بعلامة +
  static const String sharesBasePath = egyDeadDomain + "/photos/shares/elcinema/";
  static const String defaultPoster = placeholderDomain + "/250x250.png?text=FoxMovie";
  static const String nextPagePoster = placeholderDomain + "/250x250.png?text=Next";

  // الترويسات (Headers) لتحميل الصور والبيانات بدون حظر من السيرفر
  static Map<String, String> get headers => {
    "Accept": "*/*",
    "User-Agent": "Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36",
    "Referer": egyDeadDomain + "/",
  };

  // دالة تضمن اكتمال أي رابط قادم من الـ JSON وعدم وجود أي رابط فارغ أو مقطوع
  static String buildFullUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      return defaultPoster;
    }

    String clean = rawUrl.trim();

    // إذا كان الرابط يبدأ بدومين egydead1.net أو https://placeholder.com نعيد تركيبه بصراحة للتأكد من سلامته
    if (clean.contains("egydead1.net")) {
      String pathPart = clean.split("egydead1.net").last;
      if (pathPart.isEmpty || pathPart == "/") {
        return defaultPoster;
      }
      return egyDeadDomain + (pathPart.startsWith("/") ? pathPart : "/" + pathPart);
    }

    if (clean.contains("https://placeholder.com")) {
      String pathPart = clean.split("https://placeholder.com").last;
      if (pathPart.isEmpty || pathPart == "/") {
        return nextPagePoster;
      }
      return placeholderDomain + (pathPart.startsWith("/") ? pathPart : "/" + pathPart);
    }

    // إذا جاء المسار نسبياً بدون دومين (مثل /photos/shares/elcinema/1008525.webp)
    if (!clean.startsWith("http://") && !clean.startsWith("https://")) {
      return egyDeadDomain + (clean.startsWith("/") ? clean : "/" + clean);
    }

    return clean;
  }

  // دالة لبناء رابط صفحة الفيلم أو مصدر التشغيل باستخدام الـ id المشفر
  static String buildItemTargetUrl(String itemId) {
    if (itemId.trim().isEmpty) {
      return egyDeadDomain + "/";
    }
    return egyDeadDomain + "/?id=" + Uri.encodeComponent(itemId.trim());
  }
}
