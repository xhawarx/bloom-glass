<#
.SYNOPSIS
  simgeler\simgeler.json + simgeler\sablon.html'den .ico dosyaları üretir (geliştiriciler için).

.DESCRIPTION
  Şablonu Microsoft Edge (yoksa Chrome) ile görünmez açar, saydam arka planlı ekran
  görüntüsü alır, her simgeyi her boyutta keser ve çok boyutlu .ico olarak kaydeder.
  Kullanıcıların bunu çalıştırması gerekmez: üretilen .ico dosyaları depoda hazırdır.
#>
[CmdletBinding()]
param([string]$Cikti = (Join-Path $PSScriptRoot '..\simgeler'))

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$kok = Split-Path $PSScriptRoot -Parent
$veriYolu = Join-Path $kok 'simgeler\simgeler.json'
$veri = Get-Content $veriYolu -Raw -Encoding UTF8 | ConvertFrom-Json

$tarayici = @(
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Google\Chrome\Application\chrome.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $tarayici) { throw 'Edge veya Chrome bulunamadı.' }

$gecici = Join-Path $env:TEMP "bloom-simge-$PID"
New-Item -ItemType Directory -Force -Path $gecici | Out-Null
try {
    $sablon = Get-Content (Join-Path $kok 'simgeler\sablon.html') -Raw -Encoding UTF8
    $html = Join-Path $gecici 'simgeler.html'
    $json = Get-Content $veriYolu -Raw -Encoding UTF8
    [IO.File]::WriteAllText($html, $sablon.Replace('/*VERI*/', $json), (New-Object Text.UTF8Encoding $false))

    $genislik = 256 * $veri.simgeler.Count
    $yukseklik = ($veri.boyutlar | Measure-Object -Sum).Sum
    $png = Join-Path $gecici 'tuval.png'
    $argumanlar = @('--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
        '--default-background-color=00000000', "--user-data-dir=`"$gecici\profil`"",
        "--window-size=$genislik,$yukseklik", "--screenshot=`"$png`"", "`"file:///$($html -replace '\\','/')`"")
    Start-Process -FilePath $tarayici -ArgumentList $argumanlar -Wait -WindowStyle Hidden
    if (-not (Test-Path $png)) { throw 'Ekran görüntüsü alınamadı.' }

    $tuval = [Drawing.Bitmap]::FromFile($png)
    New-Item -ItemType Directory -Force -Path $Cikti | Out-Null
    try {
        for ($i = 0; $i -lt $veri.simgeler.Count; $i++) {
            $parcalar = @(); $y = 0
            foreach ($boyut in $veri.boyutlar) {
                $alan = New-Object Drawing.Rectangle ($i * 256), $y, $boyut, $boyut
                $kesit = $tuval.Clone($alan, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
                $akis = New-Object IO.MemoryStream
                $kesit.Save($akis, [Drawing.Imaging.ImageFormat]::Png)
                $parcalar += [pscustomobject]@{ Boyut = $boyut; Veri = $akis.ToArray() }
                $kesit.Dispose(); $akis.Dispose()
                $y += $boyut
            }
            # ICO: başlık + dizin + PNG verileri (Windows Vista ve sonrası PNG girdileri okur).
            $dosya = Join-Path $Cikti "$($veri.simgeler[$i].ad).ico"
            $yazar = New-Object IO.BinaryWriter ([IO.File]::Create($dosya))
            try {
                $yazar.Write([uint16]0); $yazar.Write([uint16]1); $yazar.Write([uint16]$parcalar.Count)
                $konum = 6 + 16 * $parcalar.Count
                foreach ($p in $parcalar) {
                    $b = if ($p.Boyut -ge 256) { 0 } else { $p.Boyut }
                    $yazar.Write([byte]$b); $yazar.Write([byte]$b); $yazar.Write([byte]0); $yazar.Write([byte]0)
                    $yazar.Write([uint16]1); $yazar.Write([uint16]32)
                    $yazar.Write([uint32]$p.Veri.Length); $yazar.Write([uint32]$konum)
                    $konum += $p.Veri.Length
                }
                foreach ($p in $parcalar) { $yazar.Write($p.Veri) }
            } finally { $yazar.Close() }
            Write-Host "  ✓ $($veri.simgeler[$i].ad).ico" -ForegroundColor Green
        }
        # Önizleme görseli (README için): 256 px satırı.
        $onizleme = $tuval.Clone((New-Object Drawing.Rectangle 0, 0, $genislik, 256), [Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $onizleme.Save((Join-Path $Cikti 'onizleme.png'), [Drawing.Imaging.ImageFormat]::Png)
        $onizleme.Dispose()
    } finally { $tuval.Dispose() }
} finally {
    Remove-Item $gecici -Recurse -Force -ErrorAction SilentlyContinue
}
