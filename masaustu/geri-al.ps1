<#
.SYNOPSIS
  duzenle.ps1'in yaptıklarını geri alır: taşınan öğeleri eski yerine döndürür,
  boşalan kategori klasörlerini siler ve -SadeceSimge ile verilen simgeleri kaldırır.
#>
$ErrorActionPreference = 'Stop'
$gunluk = Join-Path $PSScriptRoot 'son-duzen.json'
$simgeGunlugu = Join-Path $PSScriptRoot 'son-simgeler.json'
if (-not (Test-Path $gunluk) -and -not (Test-Path $simgeGunlugu)) { Write-Host 'Geri alınacak bir düzen bulunamadı.'; return }
. (Join-Path $PSScriptRoot '..\araclar\klasor-simge.ps1')

if (Test-Path $simgeGunlugu) {
    $klasorlerS = @(Get-Content $simgeGunlugu -Raw -Encoding UTF8 | ConvertFrom-Json)
    foreach ($klasor in $klasorlerS) {
        if (Test-Path -LiteralPath $klasor) {
            Remove-KlasorSimgesi $klasor
            [Bloom.Kabuk]::SHChangeNotify(0x00001000, 0x0005, $klasor, [IntPtr]::Zero)
        }
    }
    Remove-Item $simgeGunlugu
    Update-SimgeOnbellegi
    Write-Host "✓ $($klasorlerS.Count) klasörün simgesi kaldırıldı." -ForegroundColor Green
}

if (Test-Path $gunluk) {
    $kayitlar = @(Get-Content $gunluk -Raw -Encoding UTF8 | ConvertFrom-Json)
    $klasorler = @{}
    foreach ($k in $kayitlar) {
        if (-not (Test-Path -LiteralPath $k.hedef)) { Write-Host "  ! Bulunamadı: $($k.hedef)" -ForegroundColor Yellow; continue }
        if (Test-Path -LiteralPath $k.kaynak) { Write-Host "  ! Eski yerde aynı adda öğe var, atlandı: $($k.kaynak)" -ForegroundColor Yellow; continue }
        Move-Item -LiteralPath $k.hedef -Destination $k.kaynak
        $klasorler[(Split-Path $k.hedef -Parent)] = $true
    }
    foreach ($klasor in $klasorler.Keys) {
        Remove-KlasorSimgesi $klasor
        if (-not (Get-ChildItem -LiteralPath $klasor -Force)) { Remove-Item -LiteralPath $klasor }
    }
    Remove-Item $gunluk
    Write-Host "✓ $($kayitlar.Count) öğe eski yerine döndü." -ForegroundColor Green
}
