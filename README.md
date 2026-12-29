# MoonStar Türkçe Dil Kılavuzu Retro

> **Not:** Bu çalışma maddi çıkar gözetmeksizin, hobi olarak, nostaljik hislerle ve MoonStar'ı geliştiren **Müjdat Özalp**'in emeğine duyulan saygıyla hazırlanmıştır. Orijinal programın, resimlerinin, seslerinin ve sözlük verilerinin hakları sahiplerine aittir. Telif ya da başka herhangi bir sebeple benimle iletişime geçmekten lütfen çekinmeyin: [aliazbay10@gmail.com](mailto:aliazbay10@gmail.com) adresine yazabilir ya da bu sayfadaki **Issues** bölümünü kullanabilirsiniz.

1990'ların Windows 3.x programı MoonStar Türkçe Dil Kılavuzu'nun, görünüşü bozulmadan bugünün bilgisayarlarında çalışan sürümü. Ücretsizdir, tamamen çevrimdışı çalışır; reklam, hesap ve veri toplama yoktur.

## Müjdat Özalp anısına

MoonStar'ı, aynı adlı firmanın kurucusu Müjdat Özalp geliştirdi. Türkçe yazım denetimi, 1992'de duyurulduğunda alanının öncüsüydü. Özalp, 21 Ekim 1997 günü bir trafik kazasında, genç yaşta hayatını kaybetti. Ardında, bir kuşağın her gün kullandığı bir program bıraktı. Emeğine saygıyla, kendisini rahmetle anıyoruz.

Hikâyesinin tamamı: [MoonStar sözlük ve Müjdat Özalp anısına](https://mehmetkut.com/2018/06/moonstar-sozluk-mujdat-ozalp-anisina-tr/) (Mehmet Kut, 2018)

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

Dosyalar bu sayfadaki **Releases** bölümünde. Program Apple'a ve Microsoft'a ücretle onaylatılmadığı için iki sistem de ilk açılışta uyarır.

- **macOS (12 ve sonrası):** `.dmg` dosyasını aç, MoonStar Retro'yu Uygulamalar klasörüne sürükle. İlk açılışta uyarı çıkarsa Sistem Ayarları > Gizlilik ve Güvenlik bölümünden "Yine de Aç"a bas. Bu seçenek görünmüyorsa (bazı macOS sürümlerinde kalkıyor) Terminal'i açıp şunu yapıştır:
  ```bash
  xattr -cr "/Applications/MoonStar Retro.app"
  ```
  sonra uygulamayı tekrar aç.
- **Windows (10 ve sonrası, 64 bit):** `.zip` dosyasını bir klasöre çıkar, içindeki `MoonStar Retro.exe`yi çalıştır. İlk açılışta uyarı çıkarsa "Ek bilgi", sonra "Yine de çalıştır"a bas.

## Derleme

Flutter ile yazıldı. Uygulama `uygulama/` klasöründe:

```bash
araclar/mac_paketle.sh
```

Windows paketi Mac'te derlenemez; GitHub Actions üretir ([.github/workflows/windows.yml](.github/workflows/windows.yml)).
