<#
.SYNOPSIS
  Masaüstündeki dosya ve klasörleri numaralı kategori klasörlerine taşır (Bloom Glass "Minimal" düzeni).

.DESCRIPTION
  Varsayılan olarak yalnızca ne yapılacağını gösterir. Taşımak için -Uygula verin.
  Her taşıma "son-duzen.json" günlüğüne yazılır; geri-al.ps1 hepsini eski yerine döndürür.
  Kendi kurallarınız için kurallar.json'u kopyalayıp -Kurallar ile verin
  (ör. kurallar.kisisel.json — git'e eklenmez).

.EXAMPLE
  .\duzenle.ps1                       # önizleme
  .\duzenle.ps1 -Uygula               # taşı
  .\duzenle.ps1 -Kurallar .\kurallar.kisisel.json -Uygula
#>
[CmdletBinding()]
param(
    [string]$Kurallar = (Join-Path $PSScriptRoot 'kurallar.json'),
    [string]$Masaustu = [Environment]::GetFolderPath('Desktop'),
    [switch]$Uygula
)

$ErrorActionPreference = 'Stop'
$kural = Get-Content $Kurallar -Raw -Encoding UTF8 | ConvertFrom-Json
$gunluk = Join-Path $PSScriptRoot 'son-duzen.json'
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
