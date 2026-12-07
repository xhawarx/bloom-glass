<#
  Duvar kağıdı ve vurgu rengini doğrudan uygular (kur.ps1 ve kaldir.ps1 dot-source eder).
  .theme dosyasını açmak betikten çağrılınca güvenilir değil; bu yüzden ayarlar
  Windows'un kendi API'si ve kayıt değerleriyle yazılır.
#>

$script:DwmAnahtari = 'HKCU:\Software\Microsoft\Windows\DWM'
$script:VurguAnahtari = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'

if (-not ('Bloom.Tema' -as [type])) {
    Add-Type -Namespace 'Bloom' -Name 'Tema' -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern bool SystemParametersInfo(uint action, uint param, string value, uint flags);
[System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern System.IntPtr SendMessageTimeout(System.IntPtr h, uint msg, System.IntPtr w, string l, uint flags, uint timeout, out System.IntPtr result);
public static void AyarDegisti(string alan) {
    System.IntPtr r;
    SendMessageTimeout(new System.IntPtr(0xffff), 0x001A, System.IntPtr.Zero, alan, 2, 2000, out r); // WM_SETTINGCHANGE
}
'@
}

function Set-DuvarKagidi([string]$yol) {
    $masaustu = 'HKCU:\Control Panel\Desktop'
    Set-ItemProperty -Path $masaustu -Name 'WallpaperStyle' -Value '10'  # Doldur
    Set-ItemProperty -Path $masaustu -Name 'TileWallpaper' -Value '0'
    [void][Bloom.Tema]::SystemParametersInfo(0x0014, 0, $yol, 0x03)  # SPI_SETDESKWALLPAPER, kaydet + duyur
}

function Get-DuvarKagidi { (Get-ItemProperty 'HKCU:\Control Panel\Desktop').WallPaper }

function ConvertTo-Abgr([string]$onaltilik) {
    <# "#2563EB" → 0xFFEB6325 (Windows'un vurgu değerleri ABGR sırasındadır). #>
    $r = [Convert]::ToByte($onaltilik.Substring(1, 2), 16)
    $g = [Convert]::ToByte($onaltilik.Substring(3, 2), 16)
    $b = [Convert]::ToByte($onaltilik.Substring(5, 2), 16)
    return [int][BitConverter]::ToInt32([byte[]]($r, $g, $b, 0xFF), 0)
}

function Set-VurguRengi([string[]]$palet) {
    <#
      $palet: açıktan koyuya 8 renk ("#RRGGBB"); 4. renk (sıra 3) asıl vurgu rengidir,
      Windows'un Ayarlar > Renkler'de yaptığı gibi.
    #>
    $baytlar = foreach ($renk in $palet) {
        [Convert]::ToByte($renk.Substring(1, 2), 16); [Convert]::ToByte($renk.Substring(3, 2), 16)
        [Convert]::ToByte($renk.Substring(5, 2), 16); [byte]0
    }
    New-Item -Path $script:VurguAnahtari -Force | Out-Null
    New-ItemProperty -Path $script:VurguAnahtari -Name 'AccentPalette' -Value ([byte[]]$baytlar) -PropertyType Binary -Force | Out-Null
    New-ItemProperty -Path $script:VurguAnahtari -Name 'AccentColorMenu' -Value (ConvertTo-Abgr $palet[3]) -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $script:VurguAnahtari -Name 'StartColorMenu' -Value (ConvertTo-Abgr $palet[5]) -PropertyType DWord -Force | Out-Null

    $argb = [int]('0xC4' + $palet[3].Substring(1))
    Set-ItemProperty -Path $script:DwmAnahtari -Name 'AccentColor' -Value (ConvertTo-Abgr $palet[3]) -Type DWord
    Set-ItemProperty -Path $script:DwmAnahtari -Name 'ColorizationColor' -Value $argb -Type DWord
    Set-ItemProperty -Path $script:DwmAnahtari -Name 'ColorizationAfterglow' -Value $argb -Type DWord
    Set-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -Name 'AutoColorization' -Value '0'
    [Bloom.Tema]::AyarDegisti('ImmersiveColorSet')
}
