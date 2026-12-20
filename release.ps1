# Hızlı Matematik Avcısı - Play Store paketi (.aab) oluşturma
# Çalıştırma:  powershell -ExecutionPolicy Bypass -File .\release.ps1

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding $false

$keystore = Join-Path $env:USERPROFILE "matematikavcisi-upload.jks"
$keyProps = Join-Path $PSScriptRoot "android\key.properties"

if (-not (Test-Path $keyProps)) {
  Write-Host "1/3  Yükleme anahtarı oluşturuluyor..." -ForegroundColor Cyan

  # keytool'u Flutter'ın kullandığı Java'nın yanında bul
  $keytool = (Get-Command keytool -ErrorAction SilentlyContinue).Source
  if (-not $keytool) {
    $line = flutter doctor -v | Select-String "Java binary at:" | Select-Object -First 1
    if ($line) {
      $javaExe = $line.ToString().Split(":", 2)[1].Trim()
      $keytool = Join-Path (Split-Path $javaExe) "keytool.exe"
    }
  }
  if (-not $keytool -or -not (Test-Path $keytool)) { throw "keytool bulunamadı. Android Studio kurulu mu? 'flutter doctor -v' çıktısını kontrol et." }

  if (Test-Path $keystore) {
    Write-Host "Anahtar dosyası zaten var: $keystore" -ForegroundColor Yellow
  }

  $sec = Read-Host "Anahtar için bir şifre belirle (en az 6 karakter, UNUTMA)" -AsSecureString
  $pass = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
  if ($pass.Length -lt 6) { throw "Şifre en az 6 karakter olmalı." }

  if (-not (Test-Path $keystore)) {
    & $keytool -genkeypair -v -keystore $keystore -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 `
      -alias upload -storepass $pass -keypass $pass -dname "CN=Matematik Avcisi, C=TR"
    if ($LASTEXITCODE -ne 0) { throw "Anahtar oluşturulamadı." }
  }

  $store = $keystore.Replace("\", "/")
  $content = "storePassword=$pass`nkeyPassword=$pass`nkeyAlias=upload`nstoreFile=$store`n"
  [IO.File]::WriteAllText($keyProps, $content, $utf8)
  Write-Host "Anahtar hazır: $keystore" -ForegroundColor Green
  Write-Host "ÖNEMLİ: Bu .jks dosyasını ve şifreni yedekle (USB / bulut). Kaybedersen güncelleme yükleyemezsin." -ForegroundColor Yellow
} else {
  Write-Host "1/3  Anahtar zaten ayarlı (android\key.properties), atlanıyor." -ForegroundColor Cyan
}

Write-Host "2/3  Paket derleniyor (birkaç dakika sürebilir)..." -ForegroundColor Cyan
flutter build appbundle --release
if ($LASTEXITCODE -ne 0) { throw "Derleme başarısız." }

$aab = Join-Path $PSScriptRoot "build\app\outputs\bundle\release\app-release.aab"
Write-Host "3/3  Hazır!" -ForegroundColor Green
Write-Host "Play Console'a yüklenecek dosya:" -ForegroundColor Green
Write-Host "    $aab" -ForegroundColor Yellow
explorer.exe /select,"$aab"
