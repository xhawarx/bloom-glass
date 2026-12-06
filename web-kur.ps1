# Bloom Glass — tek satırla kurulum:
#   irm https://raw.githubusercontent.com/xhawarx/bloom-glass/main/web-kur.ps1 | iex
# En güncel Bloom Glass'ı indirir, %LOCALAPPDATA%\BloomGlass klasörüne açar ve kur.ps1'i çalıştırır.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$hedef = Join-Path $env:LOCALAPPDATA 'BloomGlass'
$zip = Join-Path $env:TEMP 'bloom-glass.zip'
$gecici = Join-Path $env:TEMP 'bloom-glass-acilan'

Write-Host 'Bloom Glass indiriliyor...' -ForegroundColor Cyan
Invoke-WebRequest -UseBasicParsing 'https://github.com/xhawarx/bloom-glass/archive/refs/heads/main.zip' -OutFile $zip
if (Test-Path $gecici) { Remove-Item $gecici -Recurse -Force }
Expand-Archive $zip -DestinationPath $gecici
$kaynak = Get-ChildItem $gecici -Directory | Select-Object -First 1

# Önceki kurulumun yedeği korunur (kaldırma için gerekli).
New-Item -ItemType Directory -Force -Path $hedef | Out-Null
Get-ChildItem $kaynak.FullName | Copy-Item -Destination $hedef -Recurse -Force
Remove-Item $zip, $gecici -Recurse -Force

Write-Host "Kuruldu: $hedef" -ForegroundColor Green
& (Join-Path $hedef 'kur.ps1')
