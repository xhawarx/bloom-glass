<#
  Windhawk modlarını arayüz açmadan kurmak için yardımcı işlevler.
  Windhawk arayüzünün yaptığını aynen yapar: modun kaynak kodunu resmi
  ramensoftware/windhawk-mods deposundan indirir, Windhawk'ın kendi derleyicisiyle
  derler ve Windhawk motorunun okuduğu kayıt defteri girdilerini yazar.
  kur.ps1 tarafından dot-source edilir; yönetici olarak çalışmalıdır.
#>

$script:ModKaynakUrl = 'https://raw.githubusercontent.com/ramensoftware/windhawk-mods/main/mods/{0}.wh.cpp'

function Get-WindhawkYollari {
    $kurulum = Join-Path $env:ProgramFiles 'Windhawk'
    $ini = Join-Path $kurulum 'windhawk.ini'
    if (-not (Test-Path $ini)) { return $null }
    $degerler = @{}
    foreach ($satir in Get-Content $ini) {
        if ($satir -match '^\s*([^=;\[]+?)\s*=\s*(.*)$') { $degerler[$Matches[1]] = $Matches[2] }
    }
    $veri = [Environment]::ExpandEnvironmentVariables($degerler['AppDataPath'])
    [pscustomobject]@{
        Kurulum    = $kurulum
        Exe        = Join-Path $kurulum 'windhawk.exe'
        Derleyici  = Join-Path $kurulum $degerler['CompilerPath']
        Motor      = Join-Path $kurulum $degerler['EnginePath']
        Veri       = $veri
        ModDosyasi = Join-Path $veri 'Engine\Mods'
        Kaynaklar  = Join-Path $veri 'ModsSource'
        Kayit      = 'HKLM:\SOFTWARE\Windhawk\Engine\Mods'
    }
}

function Get-ModUstVerisi([string]$kaynak) {
    # "// ==WindhawkMod==" bloğundaki @anahtar değer satırları (CRLF dosyalar da desteklenir).
    $kaynak = $kaynak -replace "`r`n", "`n"
    $blok = [regex]::Match($kaynak, '(?ms)^//[ \t]+==WindhawkMod==[ \t]*$(.+?)^//[ \t]+==/WindhawkMod==')
    if (-not $blok.Success) { throw 'Mod üst verisi bulunamadı' }
    $veri = @{ include = @(); exclude = @(); architecture = @() }
    foreach ($m in [regex]::Matches($blok.Groups[1].Value, '(?m)^//[ \t]+@([A-Za-z]+)[ \t]+(.+?)[ \t]*$')) {
        $anahtar = $m.Groups[1].Value
        $deger = $m.Groups[2].Value
        if ($anahtar -in 'include', 'exclude', 'architecture') { $veri[$anahtar] += $deger }
        elseif (-not $veri.ContainsKey($anahtar)) { $veri[$anahtar] = $deger }
    }
    return $veri
}

function Split-KomutSatiri([string]$metin) {
    # Tırnakları dikkate alarak boşluklardan böl (Windhawk'ın compilerOptions ayrıştırması gibi).
    $parcalar = @(); $sb = New-Object Text.StringBuilder; $tek = $false; $cift = $false
    foreach ($c in $metin.ToCharArray()) {
        if ($c -eq "'" -and -not $cift) { $tek = -not $tek }
        elseif ($c -eq '"' -and -not $tek) { $cift = -not $cift }
        elseif ([char]::IsWhiteSpace($c) -and -not $tek -and -not $cift) {
            if ($sb.Length) { $parcalar += $sb.ToString(); [void]$sb.Clear() }
        } else { [void]$sb.Append($c) }
    }
    if ($sb.Length) { $parcalar += $sb.ToString() }
    return $parcalar
}

function ConvertTo-Arguman([string]$a) {
    # Windows komut satırı için güvenli tırnaklama.
    if ($a -notmatch '[\s"]') { return $a }
    return '"' + ($a -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'
}

function Get-DerlemeHedefleri([string[]]$mimari) {
    if (-not $mimari -or $mimari.Count -eq 0) { $mimari = @('x86', 'x86-64') }
    $hedefler = @()
    foreach ($m in $mimari) {
        switch ($m) {
            'x86'    { $hedefler += [pscustomobject]@{ Hedef = 'i686-w64-mingw32'; Klasor = '32' } }
            'x86-64' { $hedefler += [pscustomobject]@{ Hedef = 'x86_64-w64-mingw32'; Klasor = '64' } }
            'amd64'  { $hedefler += [pscustomobject]@{ Hedef = 'x86_64-w64-mingw32'; Klasor = '64' } }
        }
    }
    return $hedefler
}

function Copy-DerleyiciKutuphaneleri($yol, $hedef) {
    # Windhawk arayüzü bunu açılışta yapar; arayüz hiç açılmamış olabilir diye biz de yapıyoruz.
    $kaynak = Join-Path $yol.Derleyici "$($hedef.Hedef)\bin"
    $klasor = Join-Path $yol.ModDosyasi $hedef.Klasor
    New-Item -ItemType Directory -Force -Path $klasor | Out-Null
    foreach ($cift in @(@('libc++.dll', 'libc++.whl'), @('libunwind.dll', 'libunwind.whl'), @('windhawk-mod-shim.dll', 'windhawk-mod-shim.dll'))) {
        $k = Join-Path $kaynak $cift[0]; $h = Join-Path $klasor $cift[1]
        if ((Test-Path $k) -and -not (Test-Path $h)) { Copy-Item $k $h }
    }
}

function Invoke-ModDerle($yol, [string]$kaynak, [string]$modId, [string]$surum, $hedef, [string]$dllAdi, [string[]]$ekSecenekler) {
    $clang = Join-Path $yol.Derleyici 'bin\clang++.exe'
    $cikti = Join-Path (Join-Path $yol.ModDosyasi $hedef.Klasor) $dllAdi
    $lib = Join-Path $yol.Motor "$($hedef.Klasor)\windhawk.lib"
    $argumanlar = @('-std=c++23', '-O2', '-shared', '-DUNICODE', '-D_UNICODE',
        '-DWINVER=0x0A00', '-D_WIN32_WINNT=0x0A00', '-D_WIN32_IE=0x0A00', '-DNTDDI_VERSION=0x0A000008',
        '-D__USE_MINGW_ANSI_STDIO=0', '-DWH_MOD',
        ('-DWH_MOD_ID=L"' + ($modId -replace '"', '\"') + '"'),
        ('-DWH_MOD_VERSION=L"' + ($surum -replace '"', '\"') + '"'),
        $lib, '-x', 'c++', '-', '-include', 'windhawk_api.h', '-target', $hedef.Hedef,
        '-Wl,--export-all-symbols', '-o', $cikti) + $ekSecenekler

    $bilgi = New-Object Diagnostics.ProcessStartInfo
    $bilgi.FileName = $clang
    $bilgi.Arguments = ($argumanlar | ForEach-Object { ConvertTo-Arguman $_ }) -join ' '
    $bilgi.WorkingDirectory = $yol.Derleyici
    $bilgi.UseShellExecute = $false
    $bilgi.CreateNoWindow = $true
    $bilgi.RedirectStandardInput = $true
    $bilgi.RedirectStandardOutput = $true
    $bilgi.RedirectStandardError = $true
    $islem = [Diagnostics.Process]::Start($bilgi)
    $hata = $islem.StandardError.ReadToEndAsync()
    $cikis = $islem.StandardOutput.ReadToEndAsync()
    $baytlar = (New-Object Text.UTF8Encoding $false).GetBytes($kaynak)
    $islem.StandardInput.BaseStream.Write($baytlar, 0, $baytlar.Length)
    $islem.StandardInput.Close()
    $islem.WaitForExit()
    if ($islem.ExitCode -ne 0) {
        throw "Derleme başarısız ($($hedef.Hedef)): $($hata.Result.Trim() | Select-Object -First 1)"
    }
    [void]$cikis.Result
}

function Install-WindhawkMod($yol, [string]$modId) {
    <# Modu indirir, derler ve kaydeder. Kurulan sürümü döndürür. #>
    $kaynak = (Invoke-WebRequest -UseBasicParsing -Uri ($script:ModKaynakUrl -f $modId)).Content
    if ($kaynak -is [byte[]]) { $kaynak = [Text.Encoding]::UTF8.GetString($kaynak) }
    $ust = Get-ModUstVerisi $kaynak
    if ($ust['id'] -ne $modId) { throw "Kaynaktaki mod kimliği beklenenden farklı: $($ust['id'])" }
    $surum = [string]$ust['version']

    $ekSecenekler = @()
    if ($ust['compilerOptions']) { $ekSecenekler = Split-KomutSatiri $ust['compilerOptions'] }

    $hedefler = @(Get-DerlemeHedefleri $ust['architecture'])
    if (-not $hedefler) { throw 'Bu modun mimarisi desteklenmiyor (Windhawk arayüzünden kurun)' }

    # Her mimari için aynı rastgele adlı DLL üretilir (Windhawk'ın adlandırması).
    do {
        $dllAdi = '{0}_{1}_{2}.dll' -f $modId, $surum, (Get-Random -Minimum 100000 -Maximum 1000000)
    } while ($hedefler | Where-Object { Test-Path (Join-Path (Join-Path $yol.ModDosyasi $_.Klasor) $dllAdi) })

    foreach ($h in $hedefler) {
        Copy-DerleyiciKutuphaneleri $yol $h
        Invoke-ModDerle $yol $kaynak $modId $surum $h $dllAdi $ekSecenekler
    }

    # Kaynak kodu Windhawk'ın sakladığı yere koy (arayüz modu "yüklü" olarak görsün).
    New-Item -ItemType Directory -Force -Path $yol.Kaynaklar | Out-Null
    [IO.File]::WriteAllText((Join-Path $yol.Kaynaklar "$modId.wh.cpp"), $kaynak, (New-Object Text.UTF8Encoding $false))

    $anahtar = Join-Path $yol.Kayit $modId
    $eskiDll = (Get-ItemProperty $anahtar -ErrorAction SilentlyContinue).LibraryFileName
    New-Item -Path $anahtar -Force | Out-Null
    New-ItemProperty -Path $anahtar -Name 'LibraryFileName' -Value $dllAdi -PropertyType String -Force | Out-Null
    New-ItemProperty -Path $anahtar -Name 'Disabled' -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $anahtar -Name 'Include' -Value ($ust.include -join '|') -PropertyType String -Force | Out-Null
    New-ItemProperty -Path $anahtar -Name 'Exclude' -Value ($ust.exclude -join '|') -PropertyType String -Force | Out-Null
    New-ItemProperty -Path $anahtar -Name 'Architecture' -Value ($ust.architecture -join '|') -PropertyType String -Force | Out-Null
    New-ItemProperty -Path $anahtar -Name 'Version' -Value $surum -PropertyType String -Force | Out-Null

    # Eski derlemeyi temizle (kullanımdaysa sessizce kalır, Windhawk sonra siler).
    if ($eskiDll -and $eskiDll -ne $dllAdi) {
        foreach ($h in $hedefler) {
            Remove-Item (Join-Path (Join-Path $yol.ModDosyasi $h.Klasor) $eskiDll) -ErrorAction SilentlyContinue
        }
    }
    return $surum
}

function Set-WindhawkModAyarlari($yol, [string]$modId, $ayarlar) {
    <# Mod ayarlarını tamamen değiştirir (Windhawk arayüzünün "Kaydet" düğmesi gibi). #>
    $anahtar = Join-Path $yol.Kayit $modId
    $ayarAnahtari = Join-Path $anahtar 'Settings'
    if (Test-Path $ayarAnahtari) { Remove-Item $ayarAnahtari -Recurse -Force }
    New-Item -Path $ayarAnahtari -Force | Out-Null
    $sayi = 0
    foreach ($oz in $ayarlar.PSObject.Properties) {
        $deger = $oz.Value; $tur = 'String'
        if ($deger -is [bool]) { $deger = [int]$deger; $tur = 'DWord' }
        elseif ($deger -is [int] -or $deger -is [long]) { $tur = 'DWord' }
        New-ItemProperty -Path $ayarAnahtari -Name $oz.Name -Value $deger -PropertyType $tur -Force | Out-Null
        $sayi++
    }
    $simdi = [int][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    New-ItemProperty -Path $anahtar -Name 'SettingsChangeTime' -Value $simdi -PropertyType DWord -Force | Out-Null
    return $sayi
}
