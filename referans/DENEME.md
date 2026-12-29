# Orijinali deneyerek çıkan notlar (29 Aralık 2026)

Program, Windows 98 emülatöründe çalıştırılıp pencereler tek tek açıldı. Görüntüler `windows98/` klasöründe; büyük olanlar orijinalin 1,98 katı.
Görüntülerdeki Ý, þ, ð harfleri o Windows'un Türkçe olmamasından; programın parçası değil. Programın kendi yardım metni: `cikti/yardim.txt`.

"Çıkarım" yazan maddeler denemelere uyan yorumdur, kesin değil.

## Ana pencere
- Simge menüsünde "Sadece sözlükler" var: üç düğmeli küçük pencere açılıyor, oradan "Ana Ekran" ile dönülüyor (`sadece-sozlukler.png`).
- **Karar: bu küçük görünüm uygulamaya eklenmeyecek** (Ali, 29 Aralık 2026).
- Alt pencereler ana pencerenin üstüne biner. Türkçe Denetim ise tam ekran açılır, ana pencere o sırada görünmez.

## İki sözlükte ortak
- Kutu boşken ve tek harfte iki liste de BOŞ. Liste ikinci harften sonra gelir.
- Listeden sözcük seçince kutudaki yazı değişmez; karşılıklar ve alttaki kutu değişir.
- Eşleşme yoksa iki liste ve alttaki kutu boş.
- Büyük/küçük harf fark etmez, ama I ile İ ayrıdır.

## İngilizce / Türkçe
- Önekle süzer ("li" -> liability, liable...). İlk sözcük seçili gelir.
- "auction" listede iki kez çıkar. Tanım adresi 0 olan ikincisinde orijinal de anlamsız harfler gösterir (`it-auction-bozuk.png`).

## Türkçe / İngilizce
- NOTLAR.md'deki "sol liste süzülür" bilgisi bu pencere için DOĞRU DEĞİL. Yazılan sözcüğün kökü bulunur, o kökün MTU.ING kaydındaki bütün terimler kayıttaki sırayla listelenir.
- ok, oku, okul, gel, göz kayıtları veriden okundu, beşi de ekrandaki listeyle aynı. Yani `turkce-ingilizce.tsv` bu pencereye yetmez: kök gruplaması dosyada kaybolmuş, ayrı bir çıktı gerekiyor.
- Ekli sözcük de bulunur: "geliyorum" -> gel kaydı, "okulda" ve "okuldan" -> okul kaydı. "okuld" ve "okuldan ka" -> boş.
- Çıkarım: seçili gelen satır, yazılanla baştan en çok harfi tutan ilk terim ("geliyorum" -> gelişmek, "okulda" -> okuldan kaçmak, "okumak" -> okumak).

## Türkçe Eş Anlamlılar
- Ekli sözcüğün kökü "Kök Sözcük" kutusuna yazılır: "gözlerin" -> göz, "nasılsın" -> nasıl.
- Mecaz, Argo, Renk grup adları doğrulandı. Aynı grup ikinci kez gelirse numarasız tekrar yazılır (Mecaz, Mecaz); "Mecaz 2" diye bir ad yok.
- "acı" grupları: 1.Anlam, 2.Anlam, Mecaz, 3.Anlam, Mecaz, Türemiş. `es-anlamlilar.tsv` bunları birleştiriyor, düzeltilmeli.
- Eş anlamlılar listede alfabetik sıralı; verideki sıra farklı.
- `bkz` yönlendirmesinde Kök Sözcük aranan sözcük kalır, listede onun yerine asıl başlık yazar (okul -> listede "mektep").
- Eş anlamlıya çift tıklayınca o sözcük kutuya geçer ve aranır.
- Değiştir yalnızca editörden açılınca etkin. İmleçteki sözcük kutuya seçili gelir.

## Adam Asma (Kelime Oyunu)
- Açılış: harfler soluk, puan 10000, kutu ve darağacı boş. Sözlük, Başla, İptal etkin; odak Başla'da.
- Başla: harfler etkinleşir, Sözlük ve Başla solar, odak İptal'e geçer. Sözcük aralıklı "_" ile yazılır.
- Denenen harf solar ve yazısı kalkar. Doğru harfte puan değişmez.
- Yanlış harf: sonraki çizim, puan yarıya iner, küsur atılır (5000, 2500, 1250, 625, 312, 156, 78, 39, 19).
- "?" oyun başına bir kez: bir harf açar, puanı yarıya indirir, çizim eklemez. İki denemede de en soldaki bilinmeyen harfi açtı.
- 9. yanlışta oyun biter: puan 0, adam tamam, sözcük görünür. Kazanınca çizim silinir, puan kalır. İkisinde de açılıştaki düğme düzenine dönülür.
- Sözlük düğmesi "Oyun Kelimeleri" penceresini açar: Ana Sözlükten (seçili) / Kullanıcı Sözlükten.
- Klavyeden harf basmak etkisiz. Enter oyun yokken başlatır, oyun sürerken pencereyi kapatır.

MTU.EXE'nin kodundan okunanlar (emülatörde ses dinlenemedi):
- Sesler: MT1 başlama, MT2 doğru harf (ve "?"), MT3 kaybetme, MT4 yanlış harf. Kazanmanın ayrı sesi yok. MT5 ve MT6 yazım denetiminin.
- Sözcük seçimi: sözlükten rastgele kayıt; 5-15 harfli ve sınıf bilgisi uygun olana kadar yeniden çekilir (fiil kökleri ve yumuşamış gövdeler elenir). Ana sözlükten 17.104, kullanıcı sözlüğünden 1.859 sözcük çıkar (araclar/oyun_sozcukleri.py).
- Seçilen sözlük, oyun penceresi kapansa da program açık kaldıkça geçerli; kaydedilmez.
- 7 sözcükte (BORDEAUX, GLASCOW, OTTOWA, TEXAS, WASHİNGTON, WELLİNGTON, ZİMBABWE) düğmesi olmayan bir harf var: W ya da X. Bunlar ancak "?" o harfe geldiğinde kullanılırsa kazanılır. Orijinalin verisi böyle, aynen bırakıldı.

## Klavye
- İki klavye seçilir, Ctrl+F1 ile geçilir. Seçenekler: Türkçe F, Türkçe Q, İngilizce Q. Bu kopyada 1. klavye Türkçe Q, 2. klavye Türkçe F.
- Program bu düzeni bütün yazı kutularında ve editörde bilgisayarın klavyesinden bağımsız uygular. (İlk notta "İngilizce Leb Demeden kutusunda İngilizce düzen geçerli" yazıyordu; yanlış. Edit'e basmak seçimi hemen saklıyor, deneme sırasında 1. klavye İngilizce Q kalmıştı.)
- Ctrl'li tuşlar çevrilmez; AltGr de Ctrl+Alt sayıldığı için bilgisayarın kendi karakterini yazar. Alt'lı tuşlar düzenin Alt katmanlarından gelir. CapsLock harflerde geçerli, simge tuşlarında değil. Ctrl+F1 bip sesi çıkarır, Shift'e bakmaz.
- Klavye Seçimi: Tamam da Edit de seçimi saklar ve 1. klavyeye döner; Edit'ten sonra İptal geri almaz.
- Tuşlar penceresinin başlığı 1. klavyenin adı. Tuşa basınca Karakter Listesi o karakterle açılır; hangi yolla kapatılırsa kapatılsın seçili karakter tuşa atanır, vazgeçme yok. İşaretli CapsLock / Shift / Alt saklanır.
- Edit düğmesi, seçili klavyenin tuşlarını CapsLock / Shift / Alt durumlarıyla gösterir. Düzenler MTU.INI içinde de duruyor.

## Türkçe Denetim editörü
- Açılışta panodaki metin gelir, çıkışta metin panoya kopyalanır. Çıkışta soru sorulmadı (metin değiştirilmemişti).
- Denetle (F5) hatalı sözcüğü metinde seçer; öneri yoksa Değiştir soluk. "naber" -> Haber; "nasilsin" -> asilsin, basilsin... (nailsin seçili).
- Paragraf başında küçük harf de hata sayılır: "nasılsın" -> Nasılsın.
- Denetim Opsiyonlar bu kopyada: Paragraf başı kontrol, Özel isim yumuşama, Öneri getirme, Yazarken denetim açık; Bileşik isim ve Cins isim apostrof kapalı; Şapka denetimi Var; En az harf 2.
- Kullanıcı sözlüğü: MTU, toplam 2021, tip {K3}. Listede adların yanındaki "(d)" gibi harf, ünlüyle başlayan ek gelince son sessizin neye yumuşadığını gösterir: Abant(d) -> Aband-.

## Hakkında penceresi: LİSANS UYARISI
- Ana pencerede düğmeler dışında her yere (logo, bilgisayar resmi, çerçeveler, kenar boşlukları) basınca açılır; editörde Yardım menüsünden.
- Açılırken MT2 (alkış) çalar. Tamam, Enter ve Esc kapatır.
- Yazılar MTU.EXE'de şifreli duruyor, çözülüp aynen alındı. İkinci satırın aslı "CopyRight © 1994-1995 MoonStar A.Ş."; "A.Ş." kutuya sığmadığı için ekranda görünmüyor.
- Yazı tipi Helv 8; bu pencerede 1 DLU = 1,75 x 1,625 piksel (diğerlerinde 2 x 2).

`hakkinda.png` içindeki yazı: "Bu ürün MoonStar A.Ş. tarafından üretilmiş olup, sadece İHLAS A.Ş.'nin pazarladığı bilgisayarlar üzerinde profesyonel olmayan amaçlar için kullanılabilir. Aksi 5846 sayılı Fikir ve Sanat Eserleri kanunu göre suç teşkil edecektir."
Bu, projedeki "ücretsiz program" bilgisiyle uyuşmuyor. Yayımlamadan önce hak sahibinden izin konusu netleşmeli.

## Yazım denetimi (kodundan okunanlar)
- Ek kuralları çözüldü: uygulama/lib/dil/dil_motoru.dart. Ekli sözcük aramak üç pencerede de çalışıyor. "nasilsin" için gelen dokuz öneri orijinalinkiyle aynı.
- Noktalama Hatası, Sessiz Yumuşaması, Yeni Kelime Ekleme ve Kontrol Sözlük taraması emülatörde denenmedi; MTU.EXE'nin kodundan ve pencere kaynaklarından yapıldı.
- Yazarken denetim: MT5 küçük harfle başlayan cümlede, MT6 yanlış sözcükte çalar.

Bilerek kopyalanmayan orijinal hatalar: "t" ile biten fiillerde anlamsız ikinci gövde; öneri listesinde yanlış satırın seçili gelmesi; imlecin gerisindeki ilk sözcüğün cümle başı sayılması.

Orijinalden ayrılan yerler: dosya açma/kaydetme sistemin penceresiyle (DLG 2221/2222 yerine), .BAK yedeği yok, sekme dar boşluk olarak görünür ve satır orada da bölünebilir.

## Heceleme (kodundan okunanlar)
- Genel Tanımlar'daki kutu, editörde satır sonuna sığmayan sözcüğü tireyle böler. MTU.INI'de açık geliyor; tireden önce ve sonra en az 2 harf kalır.
- Kural 4:0981, satır bölme 5:1d73, iki yana yaslama 5:2e28. Tire yalnız ekranda; dosyaya ve panoya geçmez.
- Orijinalin kodu çalıştırılıp uygulamayla karşılaştırıldı: 31.962 sözcük ve harf dizisi, 500 paragraf, fark yok. Örnekleri uygulama/test/veri/heceleme.json içinde.
- Dilbilgisine uymayan sonuçlar orijinaldeki gibi bırakıldı: "dikkat-in", "annes-in", "sa-atin", "e-lekt-rik". PR, TR ve WR'yi ayırmama denetimi orijinalde hiç tutmuyor.
- "uluslararası" elle yazılmış (u-lus-lar-ara-sı), "Atatürk" ile 50 harf ve daha uzun sözcükler hiç hecelenmez.

## Klavyede orijinalden ayrılan yerler
- Mac'te sol Option, Alt sayılır; sağ Option (AltGr) bilgisayarın karakterini yazar.
- Bilgisayarın birleştirdiği işaretler (^ + a = â) bilgisayara bırakılır.
- Orijinal, Leb Demeden kutularında harf olmayan tuşları yazdırmaz (0x1271); bizde yazılır.
- macOS Ctrl+F1'i kendisi kullanabilir (klavyeyle gezinme); o zaman Ctrl+Shift+F1 ya da Klavye Seçimi penceresi.
