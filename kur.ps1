<#
.SYNOPSIS
  Bloom Glass'ı A'dan Z'ye kurar: Windhawk, modlar, cam ayarları ve Windows teması.

.DESCRIPTION
  1. Windhawk yoksa resmi paketinden kurar (winget, yoksa GitHub sürümü).
  2. Gerekli Windhawk modlarını resmi ramensoftware/windhawk-mods deposundan indirip
     Windhawk'ın kendi derleyicisiyle derler ve etkinleştirir.
  3. Bloom Glass ayarlarını yazar, koyu mod + şeffaflığı açar, temayı uygular.
  Değiştirdiği her şeyin yedeğini "yedek" klasörüne alır; kaldir.ps1 geri yükler.

.PARAMETER Deneme
  Hiçbir şeyi değiştirmeden ne yapılacağını gösterir.

.PARAMETER TemaYok
  Windows temasını (duvar kağıdı, vurgu rengi) değiştirmez.
#>
[CmdletBinding()]
param(
    [switch]$Deneme,
    [switch]$TemaYok
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$kok = $PSScriptRoot
$yedekKlasoru = Join-Path $kok 'yedek'
. (Join-Path $kok 'araclar\windhawk-mod.ps1')
. (Join-Path $kok 'araclar\klasor-simge.ps1')
. (Join-Path $kok 'araclar\yazi-tipi.ps1')
. (Join-Path $kok 'araclar\tema.ps1')

function Yaz-Adim([string]$metin) { Write-Host "`n» $metin" -ForegroundColor Cyan }
function Yaz-Bilgi([string]$metin) { Write-Host "  $metin" }
function Yaz-Uyari([string]$metin) { Write-Host "  ! $metin" -ForegroundColor Yellow }
function Yaz-Tamam([string]$metin) { Write-Host "  ✓ $metin" -ForegroundColor Green }

$kimlik = [Security.Principal.WindowsIdentity]::GetCurrent()
$yonetici = ([Security.Principal.WindowsPrincipal]$kimlik).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $Deneme -and -not $yonetici) {
    Write-Host 'Kurulum yönetici izni istiyor; onay penceresi açılacak...'
    $argumanlar = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-File', "`"$PSCommandPath`"")
    if ($TemaYok) { $argumanlar += '-TemaYok' }
    Start-Process powershell.exe -Verb RunAs -ArgumentList $argumanlar
    return
}

if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') {
    Write-Host 'ARM64 bilgisayarlar için modları Windhawk arayüzünden kurun; bu betik x64 içindir.' -ForegroundColor Yellow
    return
}

Write-Host "Bloom Glass kurulumu$(if ($Deneme) { ' (DENEME — hiçbir şey değişmeyecek)' })" -ForegroundColor White

# ---------------------------------------------------------------- 1. Windhawk
Yaz-Adim 'Windhawk'
$yol = Get-WindhawkYollari
if ($yol) {
    Yaz-Tamam 'Windhawk yüklü'
} elseif ($Deneme) {
    Yaz-Bilgi 'Windhawk kurulacak (winget: RamenSoftware.Windhawk)'
} else {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if ($winget) {
        & winget.exe install --id RamenSoftware.Windhawk --exact --silent --accept-package-agreements --accept-source-agreements | Out-Null
    }
    if (-not (Get-WindhawkYollari)) {
        # winget yoksa: resmi GitHub sürümünden sessiz kurulum.
        $sonSurum = Invoke-RestMethod 'https://api.github.com/repos/ramensoftware/windhawk/releases/latest' -Headers @{ 'User-Agent' = 'bloom-glass' }
        $varlik = $sonSurum.assets | Where-Object name -eq 'windhawk_setup.exe' | Select-Object -First 1
        $kurulumDosyasi = Join-Path $env:TEMP 'windhawk_setup.exe'
        Invoke-WebRequest -UseBasicParsing $varlik.browser_download_url -OutFile $kurulumDosyasi
        Start-Process $kurulumDosyasi -ArgumentList '/S' -Wait
        Remove-Item $kurulumDosyasi -ErrorAction SilentlyContinue
    }
    $yol = Get-WindhawkYollari
    if (-not $yol) { throw 'Windhawk kurulamadı. https://windhawk.net adresinden elle kurup tekrar deneyin.' }
    Yaz-Tamam 'Windhawk kuruldu'
}

# ---------------------------------------------------------------- 2. Yedek
if (-not $Deneme) {
    New-Item -ItemType Directory -Force -Path $yedekKlasoru | Out-Null
    $kisisellestirme = Join-Path $yedekKlasoru 'windows-kisisellestirme.reg'
    if (-not (Test-Path $kisisellestirme)) {
        & reg.exe export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' $kisisellestirme /y | Out-Null
    }
}

# ---------------------------------------------------------------- 2b. Yazı tipi
# Modlar yazı tipini adıyla aradığı için onlardan önce kurulur.
Yaz-Adim 'Plus Jakarta Sans yazı tipi'
if (Test-YaziTipiYuklu 'Plus Jakarta Sans') {
    Yaz-Tamam 'Zaten yüklü'
} elseif ($Deneme) {
    Yaz-Bilgi 'Kurulacak (yazi-tipi\*.ttf → C:\Windows\Fonts)'
} else {
    $kurulanYaziTipleri = Join-Path $yedekKlasoru 'kurulan-yazi-tipleri.txt'
    foreach ($ttf in Get-ChildItem (Join-Path $kok 'yazi-tipi') -Filter *.ttf) {
        Add-Content -Path $kurulanYaziTipleri -Value (Install-YaziTipi $ttf.FullName)
    }
    [Bloom.YaziTipi]::Duyur()
    Yaz-Tamam 'Kuruldu'
}

# ---------------------------------------------------------------- 3. Modlar
Yaz-Adim 'Windhawk modları (ilk kurulum birkaç dakika sürebilir)'
$kurulanlarDosyasi = Join-Path $yedekKlasoru 'kurulan-modlar.txt'
$sorunlar = @()
foreach ($dosya in Get-ChildItem (Join-Path $kok 'windhawk') -Filter *.json) {
    $tanim = Get-Content $dosya.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
    $modAnahtari = if ($yol) { Join-Path $yol.Kayit $tanim.modId }
    $yuklu = $yol -and (Test-Path $modAnahtari) -and (Get-ItemProperty $modAnahtari).LibraryFileName

    if ($Deneme) {
        Yaz-Bilgi "$($tanim.modAdi): $(if ($yuklu) { 'yüklü, ayarları yazılacak' } else { 'indirilip derlenecek, ayarları yazılacak' })"
        continue
    }
    try {
        if (-not $yuklu) {
            Write-Host "  … $($tanim.modAdi) indiriliyor ve derleniyor" -NoNewline
            $surum = Install-WindhawkMod $yol $tanim.modId
            Write-Host "`r  ✓ $($tanim.modAdi) $surum kuruldu              " -ForegroundColor Green
            Add-Content -Path $kurulanlarDosyasi -Value $tanim.modId
        } else {
            # Kullanıcının önceki ayarlarını yedekle (yalnızca ilk seferde).
            $yedekDosyasi = Join-Path $yedekKlasoru "$($tanim.modId).reg"
            $ayarYolu = "HKLM\SOFTWARE\Windhawk\Engine\Mods\$($tanim.modId)\Settings"
            if (-not (Test-Path $yedekDosyasi) -and (Test-Path "HKLM:\SOFTWARE\Windhawk\Engine\Mods\$($tanim.modId)\Settings")) {
                & reg.exe export $ayarYolu $yedekDosyasi /y | Out-Null
            }
            Set-ItemProperty -Path $modAnahtari -Name 'Disabled' -Value 0 -Type DWord
        }
        $adet = Set-WindhawkModAyarlari $yol $tanim.modId $tanim.ayarlar
        Yaz-Tamam "$($tanim.modAdi): $adet Bloom Glass ayarı yazıldı"
    } catch {
        Write-Host ''
        Yaz-Uyari "$($tanim.modAdi): $($_.Exception.Message)"
        $sorunlar += $tanim.modAdi
    }
}

# ---------------------------------------------------------------- 4. Windows
Yaz-Adim 'Windows görünümü'
if (-not $Deneme) {
    $kisisel = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    Set-ItemProperty -Path $kisisel -Name 'AppsUseLightTheme' -Value 0 -Type DWord
    Set-ItemProperty -Path $kisisel -Name 'SystemUsesLightTheme' -Value 0 -Type DWord
    Set-ItemProperty -Path $kisisel -Name 'EnableTransparency' -Value 1 -Type DWord
}
Yaz-Tamam 'Koyu mod ve şeffaflık efektleri'
if (-not $TemaYok) {
    if (-not $Deneme) {
        # Önceki renkleri ve duvar kağıdını yedekle (yalnızca ilk seferde).
        $renkYedek = Join-Path $yedekKlasoru 'windows-renk.reg'
        if (-not (Test-Path $renkYedek)) {
            & reg.exe export 'HKCU\Software\Microsoft\Windows\DWM' $renkYedek /y | Out-Null
            & reg.exe export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent' (Join-Path $yedekKlasoru 'windows-vurgu.reg') /y 2>$null | Out-Null
            Set-Content -Path (Join-Path $yedekKlasoru 'duvar-kagidi.txt') -Value (Get-DuvarKagidi) -Encoding UTF8
        }
        # Koyu Bloom duvar kağıdı (Windows 11 22H2+), yoksa klasik Bloom.
        $duvar = Join-Path $env:SystemRoot 'Web\Wallpaper\Windows\img19.jpg'
        if (-not (Test-Path $duvar)) { $duvar = Join-Path $env:SystemRoot 'Web\Wallpaper\Windows\img0.jpg' }
        Set-DuvarKagidi $duvar
        Set-VurguRengi '#A9C4F9', '#7DA4F5', '#4F83F0', '#2563EB', '#1D4FC0', '#163C93', '#0E2866', '#0A1C47'
    }
    Yaz-Tamam 'Bloom duvar kağıdı ve Bloom mavisi vurgu rengi'
}

# ---------------------------------------------------------------- 4b. Klasör simgeleri
Yaz-Adim 'Buzlu cam klasör simgeleri'
if (-not $Deneme) {
    # Simgeler herkesin okuyabileceği sabit bir yere kopyalanır.
    New-Item -ItemType Directory -Force -Path $SimgeKlasoru | Out-Null
    Copy-Item (Join-Path $kok 'simgeler\*.ico') $SimgeKlasoru -Force

    # Önceki varsayılan klasör simgesini yedekle (yalnızca ilk seferde).
    $kabukYedek = Join-Path $yedekKlasoru 'kabuk-simgeleri.reg'
    $kabukYoktu = Join-Path $yedekKlasoru 'kabuk-simgeleri-yoktu.txt'
    if (-not (Test-Path $kabukYedek) -and -not (Test-Path $kabukYoktu)) {
        if (Test-Path $KabukSimgeleri) {
            & reg.exe export 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons' $kabukYedek /y | Out-Null
        } else {
            Set-Content -Path $kabukYoktu -Value 'Shell Icons anahtarı kurulumdan önce yoktu.'
        }
    }
    $klasorSimgesi = Join-Path $SimgeKlasoru 'klasor.ico'
    New-Item -Path $KabukSimgeleri -Force | Out-Null
    New-ItemProperty -Path $KabukSimgeleri -Name '3' -Value "$klasorSimgesi,0" -PropertyType String -Force | Out-Null
    New-ItemProperty -Path $KabukSimgeleri -Name '4' -Value "$klasorSimgesi,0" -PropertyType String -Force | Out-Null
    Update-SimgeOnbellegi
}
Yaz-Tamam 'Tüm klasörler buzlu cam (kategori klasörlerine masaustu\duzenle.ps1 renkli simge verir)'

# ---------------------------------------------------------------- 5. Etkinleştir
if (-not $Deneme -and $yol) {
    Yaz-Adim 'Windhawk yeniden başlatılıyor'
    Start-Process -FilePath $yol.Exe -ArgumentList '-restart', '-tray-only'
    Yaz-Tamam 'Modlar etkin'
}

Yaz-Adim 'Bitti'
if ($sorunlar) {
    Yaz-Uyari "Kurulamayanlar: $($sorunlar -join ', ') — Windhawk > Keşfet'ten elle yükleyip betiği yeniden çalıştırın."
}
Yaz-Bilgi 'Görev çubuğu birkaç saniye içinde yenilenir. Açık pencereler kapatılıp açıldığında cam görünür.'
Yaz-Bilgi 'Geri almak için: kaldir.cmd'
