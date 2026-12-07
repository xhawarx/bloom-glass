<#
.SYNOPSIS
  Bloom Glass'ı kaldırır: önceki ayarları geri yükler, Bloom Glass'ın kurduğu modları kapatır.
  Windhawk'ın kendisi kalır; tamamen kaldırmak için Ayarlar > Uygulamalar'dan kaldırın.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$kok = $PSScriptRoot
$yedekKlasoru = Join-Path $kok 'yedek'
$modlar = 'HKLM:\SOFTWARE\Windhawk\Engine\Mods'

$kimlik = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$kimlik).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host 'Yönetici izni gerekiyor; onay penceresi açılacak...'
    Start-Process powershell.exe -Verb RunAs -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-File', "`"$PSCommandPath`"")
    return
}
if (-not (Test-Path $yedekKlasoru)) { Write-Host 'Yedek bulunamadı; Bloom Glass bu bilgisayarda kurulmamış.' -ForegroundColor Yellow; return }

$simdi = [int][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()

# Bloom Glass'ın sıfırdan kurduğu modları kapat.
$kurulanlar = Join-Path $yedekKlasoru 'kurulan-modlar.txt'
if (Test-Path $kurulanlar) {
    foreach ($id in Get-Content $kurulanlar | Where-Object { $_ } | Sort-Object -Unique) {
        $anahtar = Join-Path $modlar $id
        if (Test-Path $anahtar) {
            Set-ItemProperty -Path $anahtar -Name 'Disabled' -Value 1 -Type DWord
            Write-Host "  ✓ $id kapatıldı" -ForegroundColor Green
        }
    }
}

# Bloom Glass'ın kurduğu yazı tiplerini kaldır.
$yaziTipleri = Join-Path $yedekKlasoru 'kurulan-yazi-tipleri.txt'
if (Test-Path $yaziTipleri) {
    . (Join-Path $kok 'araclar\yazi-tipi.ps1')
    foreach ($ad in Get-Content $yaziTipleri | Where-Object { $_ } | Sort-Object -Unique) {
        if (Uninstall-YaziTipi $ad) { Write-Host "  ✓ $ad kaldırıldı" -ForegroundColor Green }
        else { Write-Host "  ! $ad kullanımda; bilgisayarı yeniden başlatınca C:\Windows\Fonts'tan silebilirsin" -ForegroundColor Yellow }
    }
    [Bloom.YaziTipi]::Duyur()
}

# Varsayılan klasör simgesini geri al.
$kabuk = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons'
$kabukYedek = Join-Path $yedekKlasoru 'kabuk-simgeleri.reg'
if (Test-Path $kabukYedek) {
    if (Test-Path $kabuk) { Remove-Item $kabuk -Recurse -Force }
    & reg.exe import $kabukYedek 2>$null
    Write-Host '  ✓ Klasör simgeleri eski haline döndü' -ForegroundColor Green
} elseif (Test-Path (Join-Path $yedekKlasoru 'kabuk-simgeleri-yoktu.txt')) {
    if (Test-Path $kabuk) { Remove-Item $kabuk -Recurse -Force }
    Write-Host '  ✓ Klasör simgeleri eski haline döndü' -ForegroundColor Green
}
& "$env:SystemRoot\System32\ie4uinit.exe" -show 2>$null

# Önceden yüklü modların ve Windows'un eski ayarlarını geri yükle.
foreach ($yedek in Get-ChildItem $yedekKlasoru -Filter *.reg | Where-Object BaseName -ne 'kabuk-simgeleri') {
    if ($yedek.BaseName -notlike 'windows-*') {
        $anahtar = Join-Path $modlar $yedek.BaseName
        if (Test-Path "$anahtar\Settings") { Remove-Item "$anahtar\Settings" -Recurse -Force }
        & reg.exe import $yedek.FullName 2>$null
        if (Test-Path $anahtar) { Set-ItemProperty -Path $anahtar -Name 'SettingsChangeTime' -Value $simdi -Type DWord }
    } else {
        & reg.exe import $yedek.FullName 2>$null
    }
    Write-Host "  ✓ $($yedek.BaseName) eski haline döndü" -ForegroundColor Green
}

# Eski duvar kağıdı ve renkler.
. (Join-Path $kok 'araclar\tema.ps1')
$duvarYedek = Join-Path $yedekKlasoru 'duvar-kagidi.txt'
if (Test-Path $duvarYedek) {
    $eski = (Get-Content $duvarYedek -Encoding UTF8 -Raw).Trim()
    if ($eski -and (Test-Path -LiteralPath $eski)) { Set-DuvarKagidi $eski; Write-Host '  ✓ Duvar kağıdı eski haline döndü' -ForegroundColor Green }
}
[Bloom.Tema]::AyarDegisti('ImmersiveColorSet')

$exe = Join-Path $env:ProgramFiles 'Windhawk\windhawk.exe'
if (Test-Path $exe) { Start-Process $exe -ArgumentList '-restart', '-tray-only' }

Remove-Item $yedekKlasoru -Recurse -Force
Write-Host "`nBitti. Bazı renkler oturumu kapatıp açınca tamamen eski haline döner." -ForegroundColor White
