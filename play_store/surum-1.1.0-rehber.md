# 1.1.0 yayın rehberi

Şu an kodda hazır; mağaza kimlikleri girilene kadar sıralama ve maddi destek oyunda **gizli** kalır.

## 1. Dünya sıralaması, Android (Play Console > Play Oyun Hizmetleri)
1. Yeni oyun projesi oluştur, Android uygulamasını (com.fkt.matematikavcisi) bağla. Kimlik bilgisi için Play Console > Uygulama imzalama sayfasındaki SHA-1 kullanılır.
2. 7 sıralama tablosu aç (yüksek skor daha iyi): Dört İşlem, Tam Sayılar, Kesirler, Ondalık Sayılar, Üslü Sayılar, Köklü Sayılar, Karışık.
3. Tablo kimliklerini `lib/config.dart` > `androidLeaderboards`, proje kimliğini `android/app/src/main/res/values/games.xml` içine yaz.
4. Önce test kullanıcısıyla dene, sonra oyun hizmetlerini yayınla.

## 2. Dünya sıralaması, iPhone (App Store Connect > Game Center)
1. Aynı 7 tabloyu aç, kimlikleri `iosLeaderboards` içine yaz.
2. Xcode projesine Game Center yetkisi (`com.apple.developer.game-center`) eklenmeli; henüz eklenmedi.
3. Android ve iPhone listeleri ayrıdır, birleşmez.

## 3. Maddi destek (iki mağaza)
1. Ödeme/satıcı hesabı ve vergi-banka bilgilerini sen girersin (App Store'da Paid Apps sözleşmesi).
2. Tüketilebilir 3 ürün aç: `destek_kucuk`, `destek_orta`, `destek_buyuk`. Fiyat mağazadan okunur.

## 4. Yayından önce
- Sıralama açılırsa aşağıdaki gizlilik metni siteye konur, Play "Veri güvenliği" ve App Store "App Privacy" güncellenir.
- Ürün açılırsa Play içerik derecelendirmesinde dijital satın alma işaretlenir.
- Android: `powershell -ExecutionPolicy Bypass -File .\release.ps1`, çıkan .aab yüklenir.
- iPhone: `main` dalına gönderilince Codemagic kendisi derler. 1.0.5 incelemesi bitmeden `main` dalına gönderme.

## Gizlilik metni taslağı
**Dünya sıralaması (isteğe bağlı).** Oyuncu Google Play Games ya da Apple Game Center hesabıyla giriş yaparsa, oyun hesabındaki takma adı ve konu skorları bu hizmetlerin sıralama tablolarına gönderilir ve diğer oyunculara görünür. Oyunun içinde yazılan takma ad gönderilmez. Giriş yapmadan oyunun tamamı oynanabilir.

**Maddi destek (isteğe bağlı).** Ödemeyi Google Play ya da App Store alır; ödeme bilgilerini görmeyiz ve saklamayız.

**Güncelleme kontrolü.** Uygulama yeni sürüm olup olmadığını mağazaya sorar. Bu kontrolde bizim tarafımıza bilgi gelmez.

**Öneri e-postası.** "Öneri gönder" düğmesi e-posta uygulamasını açar. Göndermeyi seçersen adresini ve yazdıklarını yalnızca sana cevap vermek için kullanırız.
