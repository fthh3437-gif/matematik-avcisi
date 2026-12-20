# Hızlı Matematik Avcısı — Flutter

Oyunun kendisi `assets/game/index.html` dosyasında. Bu dosyanın içinde bütün görseller ve fontlar gömülü, yani oyun internetsiz çalışır. Flutter tarafı oyunu tam ekran bir WebView'da açar ve şunları ekler:

- **Paylaş butonu:** Android'in kendi paylaşım menüsünü açar (WhatsApp, Instagram vb.). Skor kartı görseli ve mesaj birlikte gider.
- **Titreşim:** Doğru cevapta hafif, yanlışta orta, can kaybında güçlü, seviye atlayınca ve boss yenilince kutlama titreşimi
- **Geri tuşu:** Oyunda basınca duraklatır, menülerde bir önceki ekrana döner, ana menüde uygulamadan çıkar.
- **Arka plan:** Uygulama arka plana alınınca oyun kendiliğinden duraklar.

Paket adı: `com.fkt.matematikavcisi`. Telefonda görünen ad: **Matematik Avcısı**

## İlk kurulum (bir kere)

Bu klasörde PowerShell aç ve şunu çalıştır:

```powershell
.\setup.ps1
```

"Running scripts is disabled" hatası alırsan önce şunu çalıştır: `Set-ExecutionPolicy -Scope Process Bypass`

Betik sırayla şunları yapar:
1. `flutter create` ile `android/` ve `ios/` klasörlerini oluşturur. Mevcut dosyalara dokunmaz.
2. Uygulama adını "Matematik Avcısı" yapar.
3. `flutter pub get` çalıştırır.
4. Uygulama ikonunu logodan üretir.

## Telefonda deneme

```powershell
flutter run
```

## Play Store için derleme

1. Yükleme anahtarı oluştur (bir kere). Bu dosyayı ve şifresini **kaybetme**; güncellemeler için gerekiyor.
   ```powershell
   keytool -genkey -v -keystore $env:USERPROFILE\upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. `android/key.properties` dosyasını oluştur:
   ```
   storePassword=ŞİFREN
   keyPassword=ŞİFREN
   keyAlias=upload
   storeFile=C:\\Users\\Fatih Kerim TIKIR\\upload-keystore.jks
   ```
3. `android/app/build.gradle.kts` (eski projelerde `build.gradle`) dosyasında imzalama ayarını yap. Adımlar Flutter'ın resmi "Build and release an Android app" sayfasında.
4. Paketi derle:
   ```powershell
   flutter build appbundle
   ```
   Çıkan dosya: `build/app/outputs/bundle/release/app-release.aab`. Play Console'a bunu yüklersin.

Sürüm güncellerken `pubspec.yaml` içindeki `version: 1.0.0+1` satırının sonundaki sayıyı her yüklemede bir artır.

## Oyunu güncellemek

Oyunda değişiklik yaptığımızda sadece `assets/game/index.html` dosyası değişir. Yeni dosyayı aynı yere koyup tekrar derlemen yeterli.

## Mağaza dosyaları

Mağaza dosyaları `play_store/` klasöründe:
- `icon-512.png`: uygulama ikonu
- `feature-graphic-1024x500.png`: tanıtım görseli
- `screenshots/`: telefon ekran görüntüleri (1080×2160)
- `gizlilik-politikasi.html`: gizlilik politikası. Bu dosyayı internette bir adreste yayınlayıp linkini Play Console'a girmen gerekiyor. GitHub Pages ya da Cloudflare Pages ücretsiz olur.

## Play Console'da çocuklarla ilgili ayarlar

Hedef kitleye 13 yaş altı çocukları eklersen Google'ın **Aile Politikası** geçerli olur. Bu oyun için durum şöyle:
- Oyun reklam içermiyor, hiçbir veri toplamıyor ve internete bağlanmıyor. İsimler ve skorlar sadece telefonda saklanıyor.
- Veri güvenliği formunda: "Veri toplanmıyor / paylaşılmıyor"
- İçerik derecelendirme anketinde: şiddet yok (meteor patlatma çizgi film tarzı), kullanıcılar arası iletişim yok.

Kesin kurallar için Play Console'daki güncel politika metnini kontrol et.
