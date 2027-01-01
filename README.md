# MoonStar Türkçe Dil Kılavuzu Retro

> **Not:** Bu çalışma maddi çıkar gözetmeksizin, hobi olarak, nostaljik hislerle ve MoonStar'ı geliştiren **Müjdat Özalp**'in emeğine duyulan saygıyla hazırlanmıştır. Orijinal programın, resimlerinin, seslerinin ve sözlük verilerinin hakları sahiplerine aittir. Telif ya da başka herhangi bir sebeple benimle iletişime geçmekten lütfen çekinmeyin: [aliazbay10@gmail.com](mailto:aliazbay10@gmail.com) adresine yazabilir ya da bu sayfadaki **Issues** bölümünü kullanabilirsiniz.

1990'ların Windows 3.x programı MoonStar Türkçe Dil Kılavuzu'nun, görünüşü bozulmadan bugünün bilgisayarlarında çalışan sürümü. Ücretsizdir, tamamen çevrimdışı çalışır; reklam, hesap ve veri toplama yoktur.

<p align="center">
  <img src="ekran-goruntuleri/ana-pencere.png" width="700" alt="MoonStar'ın ana penceresi: altı düğme, altında bilgisayar resmi ve MoonStar logosu">
</p>

## Müjdat Özalp anısına

MoonStar'ı, aynı adlı firmanın kurucusu Müjdat Özalp geliştirdi. Türkçe yazım denetimi, 1992'de duyurulduğunda alanının öncüsüydü. Özalp, 21 Ekim 1997 günü bir trafik kazasında, genç yaşta hayatını kaybetti. Ardında, bir kuşağın her gün kullandığı bir program bıraktı. Emeğine saygıyla, kendisini rahmetle anıyoruz.

Hikâyesinin tamamı: [MoonStar sözlük ve Müjdat Özalp anısına](https://mehmetkut.com/2018/06/moonstar-sozluk-mujdat-ozalp-anisina-tr/) (Mehmet Kut, 2018)

## Ekran görüntüleri

<table align="center">
  <tr>
    <td align="center" colspan="2"><img src="ekran-goruntuleri/turkce-denetim.png" width="640" alt="Türkçe Denetim editörü &quot;gidecegim&quot; sözcüğünü hatalı bulup &quot;gideceğim&quot; öneriyor"><br><b>Türkçe Denetim</b></td>
  </tr>
  <tr>
    <td align="center"><img src="ekran-goruntuleri/ingilizce-turkce.png" width="398" alt="İngilizce Türkçe sözlükte &quot;live&quot; sözcüğü ve karşılıkları"><br><b>İngilizce / Türkçe</b></td>
    <td align="center"><img src="ekran-goruntuleri/turkce-ingilizce.png" width="398" alt="Türkçe İngilizce sözlükte &quot;yaz&quot; sözcüğü ve karşılıkları"><br><b>Türkçe / İngilizce</b></td>
  </tr>
  <tr>
    <td align="center"><img src="ekran-goruntuleri/es-anlamlilar.png" width="400" alt="&quot;kara&quot; sözcüğünün anlam grupları ve eş anlamlıları"><br><b>Türkçe Eş Anlamlılar</b></td>
    <td align="center"><img src="ekran-goruntuleri/adam-asma.png" width="358" alt="Adam Asma oyununun ortası: denenen harfler, puan ve darağacı"><br><b>Adam Asma</b></td>
  </tr>
  <tr>
    <td align="center" colspan="2"><img src="ekran-goruntuleri/klavye.png" width="600" alt="Klavye penceresinde Türkçe Q klavyenin tuşları"><br><b>Klavye</b></td>
  </tr>
</table>

## Durum

| Bölüm | Durum |
| --- | --- |
| Ana pencere, Hakkında | Çalışıyor |
| İngilizce / Türkçe | Çalışıyor |
| Adam Asma | Çalışıyor |
| Türkçe / İngilizce | Çalışıyor |
| Türkçe Eş Anlamlılar | Çalışıyor |
| Türkçe Denetim | Çalışıyor |
| Klavye | Çalışıyor |

macOS'ta ve Windows'ta denendi. iPad ve Android tablet sonraki sürümde.

## Kurulum

- **[Mac için indir](https://github.com/aliazbay/moonstar-sozluk-retro/releases/download/v1.0.0/MoonStar-Retro-1.0.0-macOS.dmg)** (macOS 12 ve sonrası)
- **[Windows için indir](https://github.com/aliazbay/moonstar-sozluk-retro/releases/download/v1.0.1/MoonStar-Retro-1.0.1-Windows.zip)** (Windows 10 ve sonrası, 64 bit)

Program Apple'a ve Microsoft'a ücretle onaylatılmadığı için iki sistem de ilk açılışta uyarır.

- **macOS:** `.dmg` dosyasını aç, MoonStar Retro'yu Uygulamalar klasörüne sürükle. İlk açılışta uyarı çıkarsa Sistem Ayarları > Gizlilik ve Güvenlik bölümünden "Yine de Aç"a bas. Bu seçenek görünmüyorsa (bazı macOS sürümlerinde kalkıyor) Terminal'i açıp şunu yapıştır:
  ```bash
  xattr -cr "/Applications/MoonStar Retro.app"
  ```
  sonra uygulamayı tekrar aç.
- **Windows:** `.zip` dosyasını bir klasöre çıkar, içindeki `MoonStar Retro.exe`yi çalıştır. İlk açılışta uyarı çıkarsa "Ek bilgi", sonra "Yine de çalıştır"a bas.

## Derleme

Flutter ile yazıldı. Uygulama `uygulama/` klasöründe:

```bash
araclar/mac_paketle.sh
```

Windows paketi Mac'te derlenemez; GitHub Actions üretir ([.github/workflows/windows.yml](.github/workflows/windows.yml)).
