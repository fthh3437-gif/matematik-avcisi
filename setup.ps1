# Hızlı Matematik Avcısı - Flutter kurulum betiği
# Bu klasörde bir terminal (PowerShell) açıp çalıştır:   .\setup.ps1
# "running scripts is disabled" hatası alırsan önce:    Set-ExecutionPolicy -Scope Process Bypass

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

Write-Host "1/4  Android ve iOS klasörleri oluşturuluyor (paket: com.fkt.matematikavcisi)..." -ForegroundColor Cyan
flutter create --org com.fkt --project-name matematikavcisi --platforms android,ios .

Write-Host "2/4  Uygulama adı ayarlanıyor..." -ForegroundColor Cyan
$utf8 = New-Object System.Text.UTF8Encoding $false
$manifest = Join-Path $PSScriptRoot "android/app/src/main/AndroidManifest.xml"
$xml = [IO.File]::ReadAllText($manifest, $utf8)
$xml = $xml -replace 'android:label="[^"]*"', 'android:label="Matematik Avcısı"'
[IO.File]::WriteAllText($manifest, $xml, $utf8)

$plist = Join-Path $PSScriptRoot "ios/Runner/Info.plist"
if (Test-Path $plist) {
  $p = [IO.File]::ReadAllText($plist, $utf8)
  $p = $p -replace '(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)', '${1}Matematik Avcısı${2}'
  [IO.File]::WriteAllText($plist, $p, $utf8)
}

Write-Host "3/4  Paketler indiriliyor..." -ForegroundColor Cyan
flutter pub get

Write-Host "4/4  Uygulama ikonu oluşturuluyor..." -ForegroundColor Cyan
dart run flutter_launcher_icons

Write-Host ""
Write-Host "Hazır! Telefonu USB ile bağla (geliştirici modu + USB hata ayıklama açık) ve çalıştır:" -ForegroundColor Green
Write-Host "    flutter run" -ForegroundColor Yellow
