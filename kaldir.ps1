<#
.SYNOPSIS
  Bloom Glass'ı kaldırır: kur.ps1'in aldığı yedekleri geri yükler.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$kok = $PSScriptRoot
$yedekKlasoru = Join-Path $kok 'yedek'
$windhawkModlari = 'HKLM:\SOFTWARE\Windhawk\Engine\Mods'

$kimlik = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$kimlik).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host 'Yönetici izni gerekiyor; onay penceresi açılacak...'
    Start-Process powershell.exe -Verb RunAs -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-File', "`"$PSCommandPath`"")
    return
}

if (-not (Test-Path $yedekKlasoru)) {
    Write-Host 'Yedek bulunamadı; kur.ps1 hiç çalıştırılmamış olabilir.' -ForegroundColor Yellow
    return
}

foreach ($yedek in Get-ChildItem $yedekKlasoru -Filter *.reg) {
    if ($yedek.BaseName -ne 'windows-kisisellestirme') {
        # Mod ayarlarını temizleyip yedekteki haline döndür.
        $modAnahtari = Join-Path $windhawkModlari $yedek.BaseName
        $ayarAnahtari = Join-Path $modAnahtari 'Settings'
        if (Test-Path $ayarAnahtari) { Remove-Item -Path $ayarAnahtari -Recurse -Force }
        & reg.exe import $yedek.FullName 2>$null
        if (Test-Path $modAnahtari) {
            $simdi = [int][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
            Set-ItemProperty -Path $modAnahtari -Name 'SettingsChangeTime' -Value $simdi -Type DWord
        }
    } else {
        & reg.exe import $yedek.FullName 2>$null
    }
    Write-Host "  ✓ $($yedek.BaseName) geri yüklendi" -ForegroundColor Green
}

Write-Host "`nBitti. Eski duvar kağıdı ve vurgu rengi için Ayarlar > Kişiselleştirme > Temalar'dan önceki temanı seç." -ForegroundColor White
Write-Host 'Yedekleri silmek istersen "yedek" klasörünü kaldırabilirsin.'
