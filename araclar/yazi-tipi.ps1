<#
  Yazı tipi kurma/kaldırma yardımcıları (kur.ps1 ve kaldir.ps1 dot-source eder).
  Yazı tipleri tüm kullanıcılar için C:\Windows\Fonts'a kurulur.
#>

$script:YaziTipiKayit = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
$script:YaziTipiKlasoru = Join-Path $env:SystemRoot 'Fonts'

if (-not ('Bloom.YaziTipi' -as [type])) {
    Add-Type -Namespace 'Bloom' -Name 'YaziTipi' -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("gdi32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern int AddFontResource(string file);
[System.Runtime.InteropServices.DllImport("gdi32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern bool RemoveFontResource(string file);
[System.Runtime.InteropServices.DllImport("user32.dll")]
public static extern System.IntPtr SendMessageTimeout(System.IntPtr h, uint msg, System.IntPtr w, System.IntPtr l, uint flags, uint timeout, out System.IntPtr result);
public static void Duyur() {
    System.IntPtr r;
    SendMessageTimeout(new System.IntPtr(0xffff), 0x001D, System.IntPtr.Zero, System.IntPtr.Zero, 2, 1000, out r); // HWND_BROADCAST, WM_FONTCHANGE
}
'@
}

function Get-YaziTipiAdi([string]$dosya) {
    <# Kayıt defterindeki görünen ad, ör. "Plus Jakarta Sans Italic (TrueType)". #>
    Add-Type -AssemblyName PresentationCore
    $g = New-Object Windows.Media.GlyphTypeface ([uri]$dosya)
    $aile = $g.Win32FamilyNames['en-US']
    $yuz = $g.Win32FaceNames['en-US']
    $ad = if ($yuz -and $yuz -ne 'Regular') { "$aile $yuz" } else { $aile }
    return "$ad (TrueType)"
}

function Test-YaziTipiYuklu([string]$aile) {
    <# Aile bu bilgisayarda (tüm kullanıcılar ya da yalnızca bu kullanıcı için) kurulu mu? #>
    foreach ($kayit in $script:YaziTipiKayit, 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts') {
        if (-not (Test-Path $kayit)) { continue }
        $adlar = (Get-Item $kayit).GetValueNames()
        if ($adlar | Where-Object { $_ -like "$aile (*" -or $_ -like "$aile *(*" }) { return $true }
    }
    return $false
}

function Install-YaziTipi([string]$dosya) {
    <# Bir .ttf dosyasını kurar; kurulan dosyanın adını döndürür. #>
    $ad = Split-Path $dosya -Leaf
    $hedef = Join-Path $script:YaziTipiKlasoru $ad
    Copy-Item -LiteralPath $dosya -Destination $hedef -Force
    New-ItemProperty -Path $script:YaziTipiKayit -Name (Get-YaziTipiAdi $dosya) -Value $ad -PropertyType String -Force | Out-Null
    [void][Bloom.YaziTipi]::AddFontResource($hedef)
    return $ad
}

function Uninstall-YaziTipi([string]$ad) {
    <# Install-YaziTipi ile kurulmuş bir dosyayı kaldırır. #>
    $hedef = Join-Path $script:YaziTipiKlasoru $ad
    [void][Bloom.YaziTipi]::RemoveFontResource($hedef)
    $kayit = Get-Item $script:YaziTipiKayit
    foreach ($deger in $kayit.GetValueNames()) {
        if ($kayit.GetValue($deger) -eq $ad) { Remove-ItemProperty -Path $script:YaziTipiKayit -Name $deger }
    }
    try { Remove-Item -LiteralPath $hedef -Force -ErrorAction Stop }
    catch { return $false }  # Bir program hâlâ kullanıyor; yeniden başlatınca silinebilir.
    return $true
}
