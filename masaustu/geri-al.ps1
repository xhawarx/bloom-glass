<#
.SYNOPSIS
  duzenle.ps1'in son taşımalarını geri alır ve boşalan kategori klasörlerini siler.
#>
$ErrorActionPreference = 'Stop'
$gunluk = Join-Path $PSScriptRoot 'son-duzen.json'
if (-not (Test-Path $gunluk)) { Write-Host 'Geri alınacak bir düzen bulunamadı.'; return }

$kayitlar = @(Get-Content $gunluk -Raw -Encoding UTF8 | ConvertFrom-Json)
$klasorler = @{}
foreach ($k in $kayitlar) {
    if (-not (Test-Path -LiteralPath $k.hedef)) { Write-Host "  ! Bulunamadı: $($k.hedef)" -ForegroundColor Yellow; continue }
    if (Test-Path -LiteralPath $k.kaynak) { Write-Host "  ! Eski yerde aynı adda öğe var, atlandı: $($k.kaynak)" -ForegroundColor Yellow; continue }
    Move-Item -LiteralPath $k.hedef -Destination $k.kaynak
    $klasorler[(Split-Path $k.hedef -Parent)] = $true
}
foreach ($klasor in $klasorler.Keys) {
    if (-not (Get-ChildItem -LiteralPath $klasor -Force)) { Remove-Item -LiteralPath $klasor }
}
Remove-Item $gunluk
Write-Host "✓ $($kayitlar.Count) öğe eski yerine döndü." -ForegroundColor Green
