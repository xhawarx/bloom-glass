<#
.SYNOPSIS
  Masaüstündeki dosya ve klasörleri numaralı kategori klasörlerine taşır (Bloom Glass "Minimal" düzeni).

.DESCRIPTION
  Varsayılan olarak yalnızca ne yapılacağını gösterir. Taşımak için -Uygula verin.
  Her taşıma "son-duzen.json" günlüğüne yazılır; geri-al.ps1 hepsini eski yerine döndürür.
  Kendi kurallarınız için kurallar.json'u kopyalayıp -Kurallar ile verin
  (ör. kurallar.kisisel.json — git'e eklenmez).

  -SadeceSimge ile hiçbir şey taşınmaz: masaüstündeki her klasör yerinde kalır ve
  kategorisinin buzlu cam simgesini alır (zamanlanmış görevler, yollar bozulmaz).

.EXAMPLE
  .\duzenle.ps1                       # önizleme
  .\duzenle.ps1 -Uygula               # taşı
  .\duzenle.ps1 -Kurallar .\kurallar.kisisel.json -Uygula
  .\duzenle.ps1 -SadeceSimge -Uygula  # taşımadan simge ver
#>
[CmdletBinding()]
param(
    [string]$Kurallar = (Join-Path $PSScriptRoot 'kurallar.json'),
    [string]$Masaustu = [Environment]::GetFolderPath('Desktop'),
    [switch]$SadeceSimge,
    [switch]$Uygula
)

$ErrorActionPreference = 'Stop'
$kural = Get-Content $Kurallar -Raw -Encoding UTF8 | ConvertFrom-Json
$gunluk = Join-Path $PSScriptRoot 'son-duzen.json'
$simgeGunlugu = Join-Path $PSScriptRoot 'son-simgeler.json'
$kategoriAdlari = @($kural.kategoriler | ForEach-Object { $_.klasor })

function Esles-Ad($oge, $desenler) {
    foreach ($d in @($desenler)) { if ($d -and $oge.Name -like $d) { return $true } }
    return $false
}

function Bul-Kategori($oge) {
    # 1) Ad kuralları her şeyden önce gelir.
    foreach ($k in $kural.kategoriler) { if (Esles-Ad $oge $k.adlar) { return $k.klasor } }
    $klasorMu = $oge.PSIsContainer
    # 2) Uzantı kuralları (dosyalar).
    if (-not $klasorMu) {
        $uzanti = $oge.Extension.ToLowerInvariant()
        foreach ($k in $kural.kategoriler) { if (@($k.uzantilar) -contains $uzanti) { return $k.klasor } }
    }
    # 3) Klasörler için genel kategori.
    if ($klasorMu) {
        foreach ($k in $kural.kategoriler) { if ($k.klasorler) { return $k.klasor } }
    }
    # 4) Geri kalan.
    foreach ($k in $kural.kategoriler) { if ($k.geriKalan) { return $k.klasor } }
    return $null
}

if ($SadeceSimge) {
    $simgeler = @{}
    foreach ($k in $kural.kategoriler) { $simgeler[$k.klasor] = $k.simge }
    $plan = foreach ($oge in Get-ChildItem -LiteralPath $Masaustu -Directory -Force) {
        if (Esles-Ad $oge $kural.dokunma) { continue }
        if ($oge.Attributes -band [IO.FileAttributes]::System) { continue }
        $kategori = Bul-Kategori $oge
        $simge = if ($kategori) { $simgeler[$kategori] }
        if ($simge) { [pscustomobject]@{ Oge = $oge.Name; Kategori = $kategori; Simge = $simge } }
    }
    $plan | Group-Object Kategori | Sort-Object Name | ForEach-Object {
        Write-Host "`n$($_.Name)  →  $($_.Group[0].Simge).ico" -ForegroundColor Cyan
        $_.Group | ForEach-Object { Write-Host "   $($_.Oge)" }
    }
    if (-not $Uygula) { Write-Host "`nBu bir önizleme. Simgeleri vermek için:  -SadeceSimge -Uygula" -ForegroundColor Yellow; return }

    . (Join-Path $PSScriptRoot '..\araclar\klasor-simge.ps1')
    $verilen = @(if (Test-Path $simgeGunlugu) { Get-Content $simgeGunlugu -Raw -Encoding UTF8 | ConvertFrom-Json })
    foreach ($adim in $plan) {
        $klasor = Join-Path $Masaustu $adim.Oge
        $simge = Get-SimgeYolu $adim.Simge
        if (-not $simge) { continue }
        try {
            if (Set-KlasorSimgesi $klasor $simge) { $verilen += $klasor }
            else { Write-Host "  ! Kendi desktop.ini'si var, atlandı: $($adim.Oge)" -ForegroundColor Yellow }
        } catch {
            Write-Host "  ! Simge verilemedi: $($adim.Oge) — $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }
    @($verilen | Sort-Object -Unique) | ConvertTo-Json | Set-Content -Path $simgeGunlugu -Encoding UTF8
    Update-SimgeOnbellegi
    Write-Host "`n✓ $(@($verilen | Sort-Object -Unique).Count) klasöre buzlu cam simgesi verildi. Geri almak için: .\geri-al.ps1" -ForegroundColor Green
    return
}

$plan = @()
foreach ($oge in Get-ChildItem -LiteralPath $Masaustu -Force) {
    if ($kategoriAdlari -contains $oge.Name) { continue }
    if (Esles-Ad $oge $kural.dokunma) { continue }
    if ($oge.Attributes -band [IO.FileAttributes]::System) { continue }
    if ($kural.kisayollariBirak -and $oge.Extension -in '.lnk', '.url') { continue }
    $hedef = Bul-Kategori $oge
    if ($hedef) { $plan += [pscustomobject]@{ Oge = $oge.Name; Kategori = $hedef } }
}

if (-not $plan) { Write-Host 'Taşınacak bir şey yok; masaüstü zaten düzenli.'; return }

$plan | Sort-Object Kategori, Oge | Group-Object Kategori | ForEach-Object {
    Write-Host "`n$($_.Name)  ($($_.Count))" -ForegroundColor Cyan
    $_.Group | ForEach-Object { Write-Host "   $($_.Oge)" }
}

if (-not $Uygula) {
    Write-Host "`nBu bir önizleme. Taşımak için:  .\duzenle.ps1 -Uygula" -ForegroundColor Yellow
    return
}

$yapilan = @()
foreach ($adim in $plan) {
    $klasor = Join-Path $Masaustu $adim.Kategori
    if (-not (Test-Path -LiteralPath $klasor)) { New-Item -ItemType Directory -Path $klasor | Out-Null }
    $kaynak = Join-Path $Masaustu $adim.Oge
    $hedef = Join-Path $klasor $adim.Oge
    if (Test-Path -LiteralPath $hedef) {
        Write-Host "  ! Atlandı (hedefte aynı adda öğe var): $($adim.Oge)" -ForegroundColor Yellow
        continue
    }
    try {
        Move-Item -LiteralPath $kaynak -Destination $hedef
        $yapilan += [pscustomobject]@{ kaynak = $kaynak; hedef = $hedef }
    } catch {
        Write-Host "  ! Taşınamadı (açık olabilir): $($adim.Oge) — $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

$yapilan | ConvertTo-Json -Depth 3 | Set-Content -Path $gunluk -Encoding UTF8
Write-Host "`n✓ $($yapilan.Count) öğe taşındı. Geri almak için: .\geri-al.ps1" -ForegroundColor Green

# Kategori klasörlerine buzlu cam simgelerini ver.
. (Join-Path $PSScriptRoot '..\araclar\klasor-simge.ps1')
foreach ($k in $kural.kategoriler) {
    $klasor = Join-Path $Masaustu $k.klasor
    if (-not $k.simge -or -not (Test-Path -LiteralPath $klasor)) { continue }
    $simge = Get-SimgeYolu $k.simge
    if ($simge) { Set-KlasorSimgesi $klasor $simge | Out-Null }
}
Write-Host '✓ Kategori klasörlerine simgeler verildi.' -ForegroundColor Green
