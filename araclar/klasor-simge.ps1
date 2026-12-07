<#
  Klasör simgesi yardımcıları (kur.ps1, kaldir.ps1 ve masaustu\duzenle.ps1 dot-source eder).
#>

$script:SimgeKlasoru = Join-Path $env:ProgramData 'BloomGlass\simgeler'
$script:KabukSimgeleri = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons'

if (-not ('Bloom.Kabuk' -as [type])) {
    Add-Type -Namespace 'Bloom' -Name 'Kabuk' -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("shell32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern void SHChangeNotify(int wEventId, uint uFlags, string dwItem1, System.IntPtr dwItem2);
'@
}

function Get-SimgeYolu([string]$ad) {
    # Kurulmuş simgeler varsa onları, yoksa depodakileri kullan.
    foreach ($klasor in $script:SimgeKlasoru, (Join-Path (Split-Path $PSScriptRoot -Parent) 'simgeler')) {
        $yol = Join-Path $klasor "$ad.ico"
        if (Test-Path $yol) { return $yol }
    }
    return $null
}

function Set-KlasorSimgesi([string]$klasor, [string]$simge) {
    <# Bir klasöre desktop.ini ile simge verir (Windows'un "Simge değiştir" özelliğinin yaptığı). #>
    $ini = Join-Path $klasor 'desktop.ini'
    if (Test-Path -LiteralPath $ini) {
        # Başka bir programın desktop.ini'sine dokunma; yalnızca kendimizinkini yenile.
        if ([IO.File]::ReadAllText($ini) -notmatch 'BloomGlass|bloom-glass') { return $false }
        (Get-Item -LiteralPath $ini -Force).Attributes = 'Normal'
    }
    # Git deposuysa desktop.ini "izlenmeyen dosya" olarak görünmesin.
    $haric = Join-Path $klasor '.git\info\exclude'
    if (Test-Path -LiteralPath (Join-Path $klasor '.git\info') -PathType Container) {
        $satirlar = if (Test-Path -LiteralPath $haric) { @(Get-Content -LiteralPath $haric) } else { @() }
        if ($satirlar -notcontains 'desktop.ini') { Add-Content -LiteralPath $haric -Value 'desktop.ini' }
    }
    $icerik = "[.ShellClassInfo]`r`nIconResource=$simge,0`r`n[ViewState]`r`nMode=`r`nVid=`r`nFolderType=Generic`r`n"
    [IO.File]::WriteAllText($ini, $icerik, [Text.Encoding]::Unicode)
    (Get-Item -LiteralPath $ini -Force).Attributes = 'Hidden, System, Archive'
    $k = Get-Item -LiteralPath $klasor -Force
    $k.Attributes = $k.Attributes -bor [IO.FileAttributes]::ReadOnly
    [Bloom.Kabuk]::SHChangeNotify(0x00001000, 0x0005, $klasor, [IntPtr]::Zero)  # SHCNE_UPDATEDIR, SHCNF_PATHW
    return $true
}

function Remove-KlasorSimgesi([string]$klasor) {
    $ini = Join-Path $klasor 'desktop.ini'
    if (Test-Path -LiteralPath $ini) {
        $metin = [IO.File]::ReadAllText($ini)
        if ($metin -notmatch 'BloomGlass|bloom-glass') { return }
        Remove-Item -LiteralPath $ini -Force
    }
    $k = Get-Item -LiteralPath $klasor -Force -ErrorAction SilentlyContinue
    if ($k) { $k.Attributes = $k.Attributes -band (-bnot [IO.FileAttributes]::ReadOnly) }
}

function Update-SimgeOnbellegi {
    # Kabuğa "simgeler değişti" de; Explorer önbelleği yeniler.
    & "$env:SystemRoot\System32\ie4uinit.exe" -show 2>$null
    [Bloom.Kabuk]::SHChangeNotify(0x08000000, 0x0000, $null, [IntPtr]::Zero)  # SHCNE_ASSOCCHANGED
}
