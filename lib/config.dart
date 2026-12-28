/// Mağaza panellerinde oluşturulan kimlikler. Boş bırakılan özellik oyunda gizlenir.
class AppConfig {
  static const packageName = 'com.fkt.matematikavcisi';
  static const feedbackMail = 'fktdev@gmail.com';

  /// Google Play Games sıralama kimlikleri (Play Console > Play Oyun Hizmetleri).
  /// Ayrıca android/app/src/main/res/values/games.xml içindeki proje kimliği gerekir.
  static const androidLeaderboards = <String, String>{
    'dort': 'CgkIzZfIxeAXEAIQAA',
    'tam': 'CgkIzZfIxeAXEAIQAQ',
    'kesir': 'CgkIzZfIxeAXEAIQAg',
    'ondalik': 'CgkIzZfIxeAXEAIQAw',
    'us': 'CgkIzZfIxeAXEAIQBA',
    'kok': 'CgkIzZfIxeAXEAIQBQ',
    'mix': 'CgkIzZfIxeAXEAIQBg',
  };

  /// Game Center sıralama kimlikleri (App Store Connect > Game Center).
  static const iosLeaderboards = <String, String>{
    'dort': 'com.fkt.matematikavcisi.dort',
    'tam': 'com.fkt.matematikavcisi.tam',
    'kesir': 'com.fkt.matematikavcisi.kesir',
    'ondalik': 'com.fkt.matematikavcisi.ondalik',
    'us': 'com.fkt.matematikavcisi.us',
    'kok': 'com.fkt.matematikavcisi.kok',
    'mix': 'com.fkt.matematikavcisi.mix',
  };

  /// Tüketilebilir ürünler; iki mağazada da aynı kimlikle açılmalı.
  /// Mağazada bulunamayan ürün oyunda gösterilmez.
  static const tips = <String, String>{
    'destek_kucuk': 'Küçük',
    'destek_orta': 'Orta',
    'destek_buyuk': 'Büyük',
  };
}
