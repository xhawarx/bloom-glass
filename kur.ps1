<#
.SYNOPSIS
  Bloom Glass temasını kurar: Windows koyu mod + şeffaflık, Bloom teması ve Windhawk mod ayarları.

.DESCRIPTION
  - Değiştirdiği her ayarın yedeğini "yedek" klasörüne alır (kaldir.ps1 bunları geri yükler).
  - Windhawk modlarını kendisi kurmaz; yüklü olanların ayarlarını yazar, eksikleri listeler.
  - Windhawk ayarları HKLM altında durduğu için yönetici izni ister.

.PARAMETER Deneme
  Hiçbir şeyi değiştirmeden ne yapılacağını gösterir.

.PARAMETER TemaYok
  Windows temasını (.theme) uygulamaz; yalnızca Windhawk ayarlarını yazar.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\kur.ps1 -Deneme
#>
[CmdletBinding()]
param(
    [switch]$Deneme,
    [switch]$TemaYok
)

$ErrorActionPreference = 'Stop'
$kok = $PSScriptRoot
$yedekKlasoru = Join-Path $kok 'yedek'
$windhawkModlari = 'HKLM:\SOFTWARE\Windhawk\Engine\Mods'

function Yaz-Adim([string]$metin) { Write-Host "`n» $metin" -ForegroundColor Cyan }
function Yaz-Bilgi([string]$metin) { Write-Host "  $metin" }
function Yaz-Uyari([string]$metin) { Write-Host "  ! $metin" -ForegroundColor Yellow }
function Yaz-Tamam([string]$metin) { Write-Host "  ✓ $metin" -ForegroundColor Green }

function Test-Yonetici {
    $kimlik = [Security.Principal.WindowsIdentity]::GetCurrent()
    return ([Security.Principal.WindowsPrincipal]$kimlik).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Yönetici değilsek kendimizi yükseltilmiş olarak yeniden başlat (deneme modunda gerekmez).
if (-not $Deneme -and -not (Test-Yonetici)) {
    Write-Host 'Windhawk ayarlarını yazmak için yönetici izni gerekiyor; onay penceresi açılacak...'
    $argumanlar = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-File', "`"$PSCommandPath`"")
    if ($TemaYok) { $argumanlar += '-TemaYok' }
    Start-Process powershell.exe -Verb RunAs -ArgumentList $argumanlar
    return
}

Write-Host "Bloom Glass kurulumu$(if ($Deneme) { ' (DENEME — hiçbir şey değişmeyecek)' })" -ForegroundColor White

# ---------------------------------------------------------------- Yedek
Yaz-Adim 'Yedek alınıyor'
if (-not $Deneme) {
    New-Item -ItemType Directory -Force -Path $yedekKlasoru | Out-Null
    $kisisellestirme = Join-Path $yedekKlasoru 'windows-kisisellestirme.reg'
    if (-not (Test-Path $kisisellestirme)) {
        & reg.exe export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' $kisisellestirme /y | Out-Null
        Yaz-Tamam 'Windows kişiselleştirme ayarları yedeklendi'
    } else {
        Yaz-Bilgi 'Önceki yedek korunuyor (ilk kurulumdaki hali geri yüklenir)'
    }
} else {
    Yaz-Bilgi "Yedekler şuraya alınacak: $yedekKlasoru"
}

# ---------------------------------------------------------------- Windows
Yaz-Adim 'Windows: koyu mod ve şeffaflık'
$kisisel = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
foreach ($ad in 'AppsUseLightTheme', 'SystemUsesLightTheme') {
    if (-not $Deneme) { Set-ItemProperty -Path $kisisel -Name $ad -Value 0 -Type DWord }
}
if (-not $Deneme) { Set-ItemProperty -Path $kisisel -Name 'EnableTransparency' -Value 1 -Type DWord }
Yaz-Tamam 'Koyu mod ve şeffaflık efektleri açık'

# ---------------------------------------------------------------- Windhawk
Yaz-Adim 'Windhawk mod ayarları'
$windhawkVar = Test-Path $windhawkModlari
if (-not $windhawkVar) {
    Yaz-Uyari 'Windhawk bulunamadı. Önce kur:  winget install RamenSoftware.Windhawk'
}

$eksikModlar = @()
foreach ($dosya in Get-ChildItem (Join-Path $kok 'windhawk') -Filter *.json) {
    $tanim = Get-Content $dosya.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
    $modAnahtari = Join-Path $windhawkModlari $tanim.modId
    $ayarAnahtari = Join-Path $modAnahtari 'Settings'

    if (-not $windhawkVar -or -not (Test-Path $modAnahtari)) {
        $eksikModlar += $tanim.modAdi
        Yaz-Uyari "$($tanim.modAdi): yüklü değil, atlandı"
        continue
    }

    $mevcut = @()
    if (Test-Path $ayarAnahtari) { $mevcut = @((Get-Item $ayarAnahtari).Property) }

    # Yazılacak dizilerin kökleri (ör. "controlStyles["): eski öğeleri temizlenir.
    $yeniAdlar = @($tanim.ayarlar.PSObject.Properties.Name)
    $diziKokleri = @($yeniAdlar | Where-Object { $_ -match '\[' } | ForEach-Object { ($_ -split '\[')[0] + '[' } | Sort-Object -Unique)

    if (-not $Deneme) {
        $yedekDosyasi = Join-Path $yedekKlasoru "$($tanim.modId).reg"
        if (-not (Test-Path $yedekDosyasi) -and (Test-Path $ayarAnahtari)) {
            $regYolu = $ayarAnahtari -replace '^HKLM:\\', 'HKLM\'
            & reg.exe export $regYolu $yedekDosyasi /y | Out-Null
        }
        if (-not (Test-Path $ayarAnahtari)) { New-Item -Path $ayarAnahtari -Force | Out-Null }
        foreach ($ad in $mevcut) {
            foreach ($k in $diziKokleri) {
                if ($ad.StartsWith($k)) { Remove-ItemProperty -Path $ayarAnahtari -Name $ad; break }
            }
        }
    }

    $yazilan = 0
    foreach ($oz in $tanim.ayarlar.PSObject.Properties) {
        $diziOgesi = $oz.Name -match '\['
        # Dizi olmayan bir ayar modda yoksa adı yanlış olabilir: yazmak yerine uyar.
        if (-not $diziOgesi -and $mevcut.Count -gt 0 -and $mevcut -notcontains $oz.Name) {
            Yaz-Uyari "$($tanim.modAdi): '$($oz.Name)' ayarı bu mod sürümünde yok, atlandı"
            continue
        }
        $deger = $oz.Value
        $tur = 'String'
        if ($deger -is [bool]) { $deger = [int]$deger; $tur = 'DWord' }
        elseif ($deger -is [int] -or $deger -is [long]) { $tur = 'DWord' }
        if (-not $Deneme) {
            New-ItemProperty -Path $ayarAnahtari -Name $oz.Name -Value $deger -PropertyType $tur -Force | Out-Null
        }
        $yazilan++
    }

    if (-not $Deneme) {
        # Windhawk, ayarların değiştiğini bu zaman damgasından anlar.
        $simdi = [int][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
        Set-ItemProperty -Path $modAnahtari -Name 'SettingsChangeTime' -Value $simdi -Type DWord
    }
    Yaz-Tamam "$($tanim.modAdi): $yazilan ayar $(if ($Deneme) { 'yazılacak' } else { 'yazıldı' })"
}

# ---------------------------------------------------------------- Tema
if (-not $TemaYok) {
    Yaz-Adim 'Windows teması'
    $tema = Join-Path $kok 'tema\BloomGlass.theme'
    if ($Deneme) { Yaz-Bilgi "Uygulanacak: $tema" }
    else {
        Start-Process -FilePath $tema
        Yaz-Tamam 'Bloom Glass teması uygulandı (Ayarlar penceresi açılabilir, kapatabilirsin)'
    }
}

# ---------------------------------------------------------------- Özet
Yaz-Adim 'Bitti'
if ($eksikModlar.Count) {
    Yaz-Uyari 'Şu modları Windhawk > Keşfet bölümünden yükleyip bu betiği yeniden çalıştır:'
    $eksikModlar | ForEach-Object { Yaz-Bilgi "  - $_" }
}
Yaz-Bilgi 'Değişiklik hemen görünmezse Windhawk''ta ilgili modu kapatıp açın ya da oturumu yeniden açın.'
Yaz-Bilgi 'Geri almak için: .\kaldir.ps1'
