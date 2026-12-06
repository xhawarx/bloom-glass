# Bloom Glass

Windows 11 için buzlu cam teması: Bloom duvar kağıdının mavisiyle tonlanmış şeffaf görev çubuğu, Dosya Gezgini, Başlat menüsü ve pencereler — üstüne tek komutla düzenlenen sade bir masaüstü.

> *A frosted-glass theme for Windows 11, built on [Windhawk](https://windhawk.net). English summary at the bottom.*

## Neler var?

| Parça | Ne yapar | Dosya |
|---|---|---|
| Windows teması | Koyu mod, Bloom duvar kağıdı, mavi vurgu rengi | `tema/BloomGlass.theme` |
| Görev çubuğu | Mavi tonlu bulanık cam, kenarlıksız, yuvarlak menüler | `windhawk/gorev-cubugu.json` |
| Dosya Gezgini | Tüm pencere akrilik cam | `windhawk/dosya-gezgini.json` |
| Başlat menüsü | Buzlu cam Başlat | `windhawk/baslat-menusu.json` |
| Pencereler | Diğer uygulamalara da cam arka plan | `windhawk/pencereler.json` |
| Masaüstü düzeni | Dosyaları numaralı kategori klasörlerine toplar | `masaustu/` |

## Kurulum

1. **Windhawk'ı kur** (ücretsiz, açık kaynak):
   ```powershell
   winget install RamenSoftware.Windhawk
   ```
2. **Modları yükle** — Windhawk › *Keşfet* bölümünde ara ve *Yükle*'ye bas:
   - Windows 11 Taskbar Styler
   - Windows 11 File Explorer Styler
   - Windows 11 Start Menu Styler
   - Translucent Windows

   İstemediğini atlayabilirsin; betik yalnızca yüklü olanları ayarlar.
3. **Bloom Glass'ı uygula** — bu klasörde PowerShell aç:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\kur.ps1 -Deneme
   ```
   Önce ne yapılacağını görürsün. Tamamsa `-Deneme` olmadan çalıştır (yönetici onayı ister):
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\kur.ps1
   ```

Değişiklik hemen görünmezse Windhawk'ta modu kapatıp aç ya da oturumu yeniden aç.

### Kaldırma

```powershell
powershell -ExecutionPolicy Bypass -File .\kaldir.ps1
```

`kur.ps1` ilk çalıştığında eski ayarlarını `yedek/` klasörüne alır; `kaldir.ps1` onları geri yükler.

## Masaüstü düzeni

```powershell
cd masaustu
.\duzenle.ps1            # önizleme — hiçbir şey taşınmaz
.\duzenle.ps1 -Uygula    # taşı
.\geri-al.ps1            # son düzeni geri al
```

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

## Gereksinimler

- Windows 11 22H2 veya üstü
- Windhawk 1.7+

## Katkı

Yeni ton, yeni kategori kuralı ya da başka bir mod için ayar eklemek istersen pull request aç. Her mod ayarı `windhawk/` altında ayrı bir JSON; biçimi mevcut dosyalarla aynı tut.

Bloom Glass, Windhawk ve modlarının yazarlarıyla bağlantılı değildir; onların açık kaynak çalışmalarının üzerine kurulmuş bir ayar paketidir.

## Lisans

[MIT](LICENSE)

---

### English

Bloom Glass is a frosted-glass look for Windows 11: a blue-tinted translucent taskbar, File Explorer, Start menu and windows, plus an optional desktop organizer. Install [Windhawk](https://windhawk.net) and the four mods listed above, then run `kur.ps1 -Deneme` (dry run) and `kur.ps1`. `kaldir.ps1` restores your previous settings. The desktop organizer (`masaustu/duzenle.ps1`) previews by default and only moves files with `-Uygula`; `geri-al.ps1` undoes it.
