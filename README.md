# Bloom Glass

Windows 11 için buzlu cam teması: Bloom duvar kağıdının mavisiyle tonlanmış şeffaf görev çubuğu, Dosya Gezgini, Başlat menüsü ve pencereler — üstüne tek komutla düzenlenen sade bir masaüstü.

> *A frosted-glass theme for Windows 11, built on [Windhawk](https://windhawk.net). English summary at the bottom.*

## Neler var?

| Parça | Ne yapar | Dosya |
|---|---|---|
| Windows teması | Koyu mod, koyu Bloom duvar kağıdı, Bloom mavisi vurgu rengi | `araclar/tema.ps1` (elle uygulamak için `tema/BloomGlass.theme`) |
| Görev çubuğu | Mavi tonlu bulanık cam, kenarlıksız, yuvarlak menüler | `windhawk/gorev-cubugu.json` |
| Dosya Gezgini | Tüm pencere akrilik cam | `windhawk/dosya-gezgini.json` |
| Başlat menüsü | Buzlu cam Başlat | `windhawk/baslat-menusu.json` |
| Pencereler | Diğer uygulamalara da cam arka plan | `windhawk/pencereler.json` |
| Yazı tipi | Gezgin, masaüstü, görev çubuğu, Başlat, Arama ve Ayarlar'da [Plus Jakarta Sans](https://github.com/tokotype/PlusJakartaSans) | `windhawk/yazi-tipi.json`, `yazi-tipi/` |
| Klasör simgeleri | Buzlu cam klasörler; kategoriye göre renk ve amblem | `simgeler/` |
| Masaüstü düzeni | Dosyaları kategori klasörlerine toplar ya da yalnızca simge verir | `masaustu/` |

![Buzlu cam klasör simgeleri](simgeler/onizleme.png)

## Kurulum — tek adım

**Yol 1 · Tek satır.** PowerShell'i aç, yapıştır, Enter:

```powershell
irm https://raw.githubusercontent.com/xhawarx/bloom-glass/main/web-kur.ps1 | iex
```

**Yol 2 · Tek tık.** Sağ üstteki *Code › Download ZIP* ile indir, klasörü aç, **`kur.cmd`**'ye çift tıkla.

Her iki yolda da yönetici onayı istenir, sonra her şey kendiliğinden kurulur:

1. [Windhawk](https://windhawk.net) yoksa resmi paketinden kurulur.
2. Plus Jakarta Sans yazı tipi kurulur (zaten yüklüyse atlanır).
3. Beş mod resmi [windhawk-mods](https://github.com/ramensoftware/windhawk-mods) deposundan indirilip Windhawk'ın kendi derleyicisiyle derlenir: Windows 11 Taskbar Styler, Windows 11 File Explorer Styler, Windows 11 Start Menu Styler, Translucent Windows, Change More Fonts.
4. Bloom Glass ayarları yazılır, koyu mod + şeffaflık açılır, tema uygulanır.
5. Varsayılan klasör simgesi buzlu cam olur.

İlk kurulum modları derlediği için birkaç dakika sürebilir. Önce ne yapılacağını görmek istersen: `kur.cmd -Deneme`. Duvar kağıdına dokunmasın istersen: `kur.cmd -TemaYok`.

Açık pencereler kapatılıp açıldığında cam görünür. Bir şey değişmediyse oturumu kapatıp aç.

### Kaldırma

**`kaldir.cmd`**'ye çift tıkla. Kurulumdan önceki ayarların geri gelir, Bloom Glass'ın kurduğu modlar kapatılır. Windhawk'ın kendisi kalır; istersen Ayarlar › Uygulamalar'dan kaldırabilirsin.

## Masaüstü düzeni

```powershell
cd masaustu
.\duzenle.ps1            # önizleme — hiçbir şey taşınmaz
.\duzenle.ps1 -Uygula    # taşı
.\geri-al.ps1            # son düzeni geri al
```

### Taşımadan yalnızca simge

Klasörlerin yerinde kalmalı mı (zamanlanmış görevler, git depoları, açık programlar yollarına bağlıysa)? O zaman hiçbir şey taşınmaz, her klasör kategorisinin renkli buzlu cam simgesini alır:

```powershell
.\duzenle.ps1 -SadeceSimge            # önizleme
.\duzenle.ps1 -SadeceSimge -Uygula    # simgeleri ver
.\geri-al.ps1                         # simgeleri kaldır
```

Windows, içi dolu klasörlerin büyük simgelerinde varsayılan simge yerine klasörün içeriğini gösterir; masaüstünde de cam görünmesi için klasöre kendi simgesi verilmelidir — bu komut bunu yapar. Kendi `desktop.ini`'si olan klasörlere dokunulmaz; git depolarında `desktop.ini` yerel olarak yok sayılır. Simgeler hemen görünmezse masaüstünde F5'e bas ya da Görev Yöneticisi'nden Windows Gezgini'ni yeniden başlat.

### Kurallar

Varsayılan kurallar (`kurallar.json`) dosyaları türüne göre ayırır: Projeler, Arşivler, Belgeler, Veritabanı, Medya, Kurulum, Diğer. Kısayollar masaüstünde kalır.

Kendi kategorilerin için `kurallar.json`'u `kurallar.kisisel.json` adıyla kopyala, `adlar` listelerine joker (`*`) ile klasör/dosya adlarını yaz ve `-Kurallar .\kurallar.kisisel.json` ile çalıştır. `*.kisisel.json` dosyaları git'e eklenmez.

## Kendi tonunu seç

Renk tek yerde: `windhawk/gorev-cubugu.json` içindeki `BloomCam` sabiti ve `windhawk/pencereler.json` içindeki `AccentBlurBehind`. Değer `AARRGGBB` biçiminde; ilk iki hane saydamlık.

| Ton | Değer |
|---|---|
| Bloom mavisi (varsayılan) | `3A0B1E4D` |
| Gece moru | `3A2A0B4D` |
| Duman grisi | `3A232323` |
| Zümrüt | `3A0B3D2E` |

Başka bir yazı tipi için onu Windows'a kur ve `windhawk/yazi-tipi.json` içindeki `General.FontFamily` değerine ailesinin adını yaz (Ayarlar › Kişiselleştirme › Yazı tipleri'nde göründüğü gibi). Yazı tipini bazı programlarda kapatmak için `ProcessOverrides` satırına programın adını ve `"Mode": "disabled"` yaz.

Klasör simgelerinin renkleri ve amblemleri `simgeler/simgeler.json` içinde. Değiştirdikten sonra `araclar\simge-uret.ps1` ile yeniden üret (Microsoft Edge gerekir).

## Gereksinimler

- Windows 11 22H2 veya üstü
- Windhawk 1.7+

## Katkı

Yeni ton, yeni kategori kuralı ya da başka bir mod için ayar eklemek istersen pull request aç. Her mod ayarı `windhawk/` altında ayrı bir JSON; biçimi mevcut dosyalarla aynı tut.

Bloom Glass, Windhawk ve modlarının yazarlarıyla bağlantılı değildir; onların açık kaynak çalışmalarının üzerine kurulmuş bir ayar paketidir.

## Lisans

[MIT](LICENSE). Plus Jakarta Sans, The Plus Jakarta Sans Project Authors'a aittir ve [SIL Open Font License 1.1](yazi-tipi/OFL.txt) ile dağıtılır.

---

### English

Bloom Glass is a frosted-glass look for Windows 11: a blue-tinted translucent taskbar, File Explorer, Start menu and windows, plus an optional desktop organizer. One-line install: `irm https://raw.githubusercontent.com/xhawarx/bloom-glass/main/web-kur.ps1 | iex` — or download the ZIP and double-click `kur.cmd`. It installs Windhawk if needed, installs the Plus Jakarta Sans font (OFL), builds the five mods from the official windhawk-mods repository with Windhawk's own compiler, and applies the settings, including the font across Explorer, the taskbar, Start and Settings and a frosted-glass default folder icon. `kaldir.cmd` restores your previous settings. The desktop organizer (`masaustu/duzenle.ps1`) previews by default and only moves files with `-Uygula`; with `-SadeceSimge` it moves nothing and just gives each folder its category's colored frosted icon. `geri-al.ps1` undoes either.
