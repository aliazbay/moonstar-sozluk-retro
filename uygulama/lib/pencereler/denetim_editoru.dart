/// "MoonStar Türkçe Denetim Editörü" (DLG 2214 ve MENU, cikti/arayuz.txt).
/// Komutların yanındaki sayılar menü kaynağındaki numaralardır; davranışları
/// orijinalin yardımından (cikti/yardim.txt) ve kodundan.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../arayuz/ses.dart';
import '../arayuz/win31.dart';
import '../arayuz/win31_iletisim.dart';
import '../arayuz/win31_menu.dart';
import '../denetim/denetim_verisi.dart';
import '../denetim/dosya_islemleri.dart';
import '../denetim/metin_alani.dart';
import '../denetim/pencereler/araclar.dart';
import '../denetim/pencereler/bul.dart';
import '../denetim/pencereler/denetleme.dart';
import '../denetim/pencereler/karakter_listesi.dart';
import '../denetim/pencereler/mesaj.dart';
import '../denetim/pencereler/opsiyonlar.dart';
import '../denetim/pencereler/sozlukler.dart';
import '../denetim/pencereler/yardim.dart';
import '../dil/dil_motoru.dart';
import '../dil/metin_denetimi.dart';
import '../dil/metin_dosyasi.dart';
import '../dil/metin_islemleri.dart';
import '../klavye/klavye_pencereleri.dart';
import '../sozluk/sozluk_deposu.dart';
import 'es_anlamlilar_penceresi.dart';
import 'ingilizce_turkce_penceresi.dart';
import 'pencere_yonetimi.dart';
import 'turkce_ingilizce_penceresi.dart';

const _isimsiz = 'isimsiz';

class DenetimEditoru extends StatefulWidget {
  const DenetimEditoru({super.key});

  @override
  State<DenetimEditoru> createState() => _DenetimEditoruState();
}

class _DenetimEditoruState extends State<DenetimEditoru> {
  DenetimVerisi? _veri;

  final _metin = EditorDenetleyicisi();
  var _odak = FocusNode();
  final _arananOdagi = FocusNode();
  final _alan = GlobalKey<MetinAlaniState>();
  final _menu = GlobalKey<Win31MenuluAlanState>();
  var _geriAl = UndoHistoryController();

  int _belgeNo = 0;
  SecilenDosya? _dosya;
  MetinKodlamasi _kodlama = MetinKodlamasi.utf8;
  bool _crlf = false;

  /// Son kaydedilen ya da açılan hâl.
  String _kayitli = '';
  int _oncekiUzunluk = 0;

  bool _panoDolu = false;
  bool _cikisSoruluyor = false;
  bool _anaRota = false;

  /// Açık bul penceresi: null yok, false DLG 1, true DLG 3.
  bool? _bul;
  final _aranan = TextEditingController();
  final _yeni = TextEditingController();
  BulmaSecenekleri _bulmaSecenekleri = const BulmaSecenekleri();
  Aralik? _bulunan;

  TextSelection get _secim {
    final s = _metin.selection;
    return s.isValid ? s : TextSelection.collapsed(offset: _metin.text.length);
  }

  @override
  void initState() {
    super.initState();
    _yukle();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Ayrı pencerede: kapatma düğmesine ya da programdan çıkışa basılınca
      // yerel kod önce buraya sorar.
      if (!mounted || Navigator.of(context).canPop()) return;
      _anaRota = true;
      pencereKanali.setMethodCallHandler((cagri) async => cagri.method == 'kapatmaIstegi' ? await _cikabilir() : null);
    });
  }

  @override
  void dispose() {
    if (_anaRota) pencereKanali.setMethodCallHandler(null);
    _metin.dispose();
    _odak.dispose();
    _geriAl.dispose();
    _aranan.dispose();
    _arananOdagi.dispose();
    _yeni.dispose();
    super.dispose();
  }

  Future<void> _yukle() async {
    final veri = await DenetimVerisi.yukle();
    final pano = await _panodakiMetin();
    if (!mounted) return;
    setState(() => _veri = veri);
    _belgeKoy(_yeniBelge(pano));
  }

  static Future<String> _panodakiMetin() async {
    final pano = await Clipboard.getData(Clipboard.kTextPlain);
    return (pano?.text ?? '').replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  }

  // ---- Belge ----

  /// Yeni dosyanın paragraf sonu işletim sistemininki gibidir.
  static MetinDosyasi _yeniBelge([String metin = '']) =>
      MetinDosyasi(metin, crlf: defaultTargetPlatform == TargetPlatform.windows);

  void _belgeKoy(MetinDosyasi belge, [SecilenDosya? dosya]) {
    // Alan yeniden kurulur. Odağı eskisiyle ortak olsaydı klavyeye bağlanmazdı.
    final (eskiGeriAl, eskiOdak) = (_geriAl, _odak);
    setState(() {
      _geriAl = UndoHistoryController();
      _odak = FocusNode();
      _belgeNo++;
      _dosya = dosya;
      _kodlama = belge.kodlama;
      _crlf = belge.crlf;
      _kayitli = belge.metin;
      _bulunan = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      eskiGeriAl.dispose();
      eskiOdak.dispose();
      if (mounted) _odak.requestFocus();
    });
    _yaz(belge.metin, 0);
    _baslikYaz();
  }

  void _baslikYaz() => pencereBasligi('MoonStar Türkçe Denetim Editörü - [${_dosya?.ad ?? _isimsiz}]');

  /// Metni program değiştirir; İptal et bunu da geri alır.
  void _yaz(String metin, int bas, [int? son]) {
    _oncekiUzunluk = metin.length;
    _metin.value = TextEditingValue(
      text: metin,
      selection: TextSelection(baseOffset: bas, extentOffset: son ?? bas),
    );
  }

  Uint8List _baytlar(String metin) => MetinDosyasi(metin, kodlama: _kodlama, crlf: _crlf).yaz();

  /// Metin değişmişse kaydedilsin mi diye sorar. Vazgeçilirse false.
  Future<bool> _birakilabilir() async {
    if (_metin.text == _kayitli) return true;
    final yanit = await dosyaKayitSorusu(context, _dosya?.ad ?? _isimsiz);
    if (!mounted) return false;
    return switch (yanit) {
      evet => dosyaIslemleriVar ? await _kaydet() : false,
      hayir => true,
      _ => false,
    };
  }

  Future<void> _yeniDosya() async {
    if (await _birakilabilir() && mounted) _belgeKoy(_yeniBelge());
  }

  /// Düz metin olmayan dosya açılmaz.
  Future<({SecilenDosya dosya, MetinDosyasi belge})?> _dosyaOku() async {
    final secilen = await dosyaSecVeOku();
    if (secilen == null || !mounted) return null;
    final belge = MetinDosyasi.coz(secilen.veri);
    if (belge != null) return (dosya: secilen.dosya, belge: belge);
    await uyari(context, 'Metin dosyası değil.');
    return null;
  }

  Future<void> _dosyaAc() async {
    if (!await _birakilabilir()) return;
    final okunan = await _dosyaOku();
    if (okunan != null && mounted) _belgeKoy(okunan.belge, okunan.dosya);
  }

  Future<void> _dosyaBirlestir() async {
    final okunan = await _dosyaOku();
    if (okunan != null && mounted) _yerineKoy(okunan.belge.metin);
  }

  Future<bool> _kaydet() async {
    final dosya = _dosya;
    if (dosya == null) return _farkliKaydet();
    final metin = _metin.text;
    if (!await dosyaYaz(dosya.yol, _baytlar(metin))) return false;
    _kayitli = metin;
    return true;
  }

  Future<bool> _farkliKaydet() async {
    final metin = _metin.text;
    final dosya = await dosyaFarkliYaz(_dosya?.ad ?? '$_isimsiz.txt', _baytlar(metin));
    if (dosya == null) return false;
    _kayitli = metin;
    _dosya = dosya;
    _baslikYaz();
    return true;
  }

  /// Çıkarken metin panoya kopyalanır.
  Future<bool> _cikabilir() async {
    if (_cikisSoruluyor) return false;
    _cikisSoruluyor = true;
    try {
      if (!await _birakilabilir()) return false;
      if (_metin.text.isNotEmpty) await Clipboard.setData(ClipboardData(text: _metin.text));
      return true;
    } finally {
      _cikisSoruluyor = false;
    }
  }

  Future<void> _cik() async {
    if (await _cikabilir() && mounted) await pencereKapat(context);
  }

  // ---- Edit ----

  String get _seciliMetin => _secim.textInside(_metin.text);

  /// Seçimin yerine, seçim yoksa imlecin yerine.
  void _yerineKoy(String yeni) {
    final s = _secim;
    _yaz(_metin.text.replaceRange(s.start, s.end, yeni), s.start + yeni.length);
  }

  Future<void> _kopyala() async {
    if (!_secim.isCollapsed) await Clipboard.setData(ClipboardData(text: _seciliMetin));
  }

  Future<void> _kes() async {
    if (_secim.isCollapsed) return;
    await _kopyala();
    if (mounted) _yerineKoy('');
  }

  Future<void> _yapistir() async {
    final pano = await _panodakiMetin();
    if (mounted && pano.isNotEmpty) _yerineKoy(pano);
  }

  /// Seçim yoksa imlecin altındaki harf.
  void _harfCevir(String Function(String) cevir) {
    final s = _secim, metin = _metin.text;
    final son = s.isCollapsed ? s.start + 1 : s.end;
    if (son > metin.length) return;
    _yaz(metin.replaceRange(s.start, son, cevir(metin.substring(s.start, son))), s.baseOffset, s.extentOffset);
  }

  /// Seçimin değdiği paragraflarda, seçim yoksa metnin tamamında.
  void _paragraflaraUygula(String Function(String) islem) {
    final s = _secim, metin = _metin.text;
    final a = s.isCollapsed ? (bas: 0, son: metin.length) : paragrafAraligi(metin, s.start, s.end);
    final yeni = islem(metin.substring(a.bas, a.son));
    final sonrasi = metin.replaceRange(a.bas, a.son, yeni);
    if (s.isCollapsed) {
      _yaz(sonrasi, s.start.clamp(0, sonrasi.length));
    } else {
      _yaz(sonrasi, a.bas, a.bas + yeni.length);
    }
  }

  Future<void> _paragrafSirala() async {
    final secim = await paragrafSiralamaAc(context);
    if (secim == null || !mounted) return;
    _paragraflaraUygula((m) => paragraflariSirala(m, alan: secim.alan, ayirac: secim.ayirac));
  }

  // ---- Bul ----

  void _bulAc({required bool degistirme}) {
    setState(() => _bul = degistirme);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _arananOdagi.requestFocus();
      _aranan.selection = TextSelection(baseOffset: 0, extentOffset: _aranan.text.length);
    });
  }

  void _alVeBul() {
    final a = imlectekiSozcuk(_metin.text, _secim.start);
    if (a != null) _aranan.text = _metin.text.substring(a.bas, a.son);
    _bulAc(degistirme: false);
  }

  void _bulKapat() {
    setState(() => _bul = null);
    _odak.requestFocus();
  }

  Future<void> _sonrakiniBul() async {
    final bulunan = _bulunan = metindeBul(_metin.text, _aranan.text, _secim.end, _bulmaSecenekleri);
    if (bulunan == null) return bulunamadi(context, _aranan.text);
    await _alan.currentState!.sec(bulunan.bas, bulunan.son);
  }

  /// Bulunmuş sözcük seçili duruyorsa değiştirip sonrakine geçer; durmuyorsa
  /// yalnız bulur.
  Future<void> _degistirVeBul() async {
    if (_bulunan case final b? when b.bas == _secim.start && b.son == _secim.end) {
      final konan = yerineKonacak(_seciliMetin, _yeni.text, _bulmaSecenekleri);
      _yaz(_metin.text.replaceRange(b.bas, b.son, konan), b.bas, b.bas + konan.length);
    }
    await _sonrakiniBul();
  }

  Future<void> _hepsiniDegistir() async {
    final sonuc = hepsiniDegistir(_metin.text, _aranan.text, _yeni.text, _secim.start, _bulmaSecenekleri);
    if (sonuc == null) return bulunamadi(context, _aranan.text);
    _yaz(sonuc.metin, sonuc.son.bas, sonuc.son.son);
    await _alan.currentState!.sec(sonuc.son.bas, sonuc.son.son);
  }

  // ---- Metin ----

  Future<void> _denetle() async {
    final veri = _veri!..uygula();
    final denetim = MetinDenetimi(veri.motor, _metin.text, _secim.start, paragrafBasi: veri.ayarlar.paragrafBasi);
    while (true) {
      final durak = denetim.ilerle();
      if (durak == null) return;
      await _alan.currentState!.sec(durak.bas, durak.son);
      if (!mounted) return;
      SystemSound.play(SystemSoundType.alert);
      final yanit = await _durakSor(durak);
      if (!mounted) return;
      switch (yanit?.karar) {
        case DenetimKarari.devam:
          denetim.devam(durak);
        case DenetimKarari.degistir:
          denetim.degistir(durak, yanit!.yeni);
          _yaz(denetim.metin, denetim.yer);
        case DenetimKarari.sozluk:
          // Sözcük eklendiyse denetim onu geçer, eklenmediyse yeniden sorar.
          final sozcuk = (durak as HataliSozcuk).yazilis;
          await sozlukPenceresiAc(
            context,
            veri,
            veri.kullanici,
            sozcuk: sozcuk.endsWith('.') ? sozcuk.substring(0, sozcuk.length - 1) : sozcuk,
          );
          if (!mounted) return;
        case DenetimKarari.dur || null:
          return;
      }
    }
  }

  Future<DenetimYaniti?> _durakSor(DenetimDuragi durak) {
    final (baslik, boyut, icerik) = durak is HataliSozcuk
        ? ('Hatalı veya Bilinmeyen Sözcük', hataliSozcukBoyutu, HataliSozcukPenceresi(hata: durak))
        : ('Noktalama Hatası', noktalamaHatasiBoyutu, NoktalamaHatasiPenceresi(hata: durak as NoktalamaHatasi));
    return win31IletisimAc<DenetimYaniti>(
      context,
      baslik: baslik,
      icBoyut: boyut,
      konum: _sozcuguOrtmeyenYer(iletisimDisBoyutu(boyut), const Offset(152, 78)),
      icerik: (_) => icerik,
    );
  }

  /// Pencere, metinde seçili duran sözcüğün üstüne gelmesin.
  Offset _sozcuguOrtmeyenYer(Size pencere, Offset istenen) {
    const k = 1.0 * goruntuKatsayisi;
    final kutu = context.findRenderObject()! as RenderBox;
    final ekran = _alan.currentState!.secimYeri();
    if (ekran == null) return istenen;
    final sozcuk = Rect.fromPoints(kutu.globalToLocal(ekran.topLeft) / k, kutu.globalToLocal(ekran.bottomRight) / k);
    final alan = Offset.zero & kutu.size / k;
    for (final yer in [
      istenen,
      Offset(istenen.dx, sozcuk.bottom + 4),
      Offset(istenen.dx, sozcuk.top - pencere.height - 4),
      Offset(sozcuk.right + 4, istenen.dy),
      Offset(sozcuk.left - pencere.width - 4, istenen.dy),
    ]) {
      final p = yer & pencere;
      if (!p.overlaps(sozcuk) && alan.contains(p.topLeft) && p.right <= alan.right && p.bottom <= alan.bottom) {
        return yer;
      }
    }
    return istenen;
  }

  /// Kontrol sözlüğündeki bir sonraki sözcükte durur.
  Future<void> _sozlukKontrol() async {
    final veri = _veri!..uygula();
    final s = _secim;
    final baslangic = s.isCollapsed ? imlectekiSozcuk(_metin.text, s.start)?.bas ?? s.start : s.end;
    final durak = MetinDenetimi(veri.motor, _metin.text, baslangic, kontrol: veri.kontrol.kayitlar).ilerle();
    if (durak != null) await _alan.currentState!.sec(durak.bas, durak.son);
  }

  void _yazildi(String metin) {
    final biri = metin.length == _oncekiUzunluk + 1;
    _oncekiUzunluk = metin.length;
    final veri = _veri!;
    final yer = _metin.selection.start - 1;
    if (!biri || yer < 0 || !veri.ayarlar.yazarkenDenetim || metin.codeUnitAt(yer) > 0x20) return;
    switch (yazarkenDenetle(veri.motor, metin, yer, paragrafBasi: veri.ayarlar.paragrafBasi)) {
      case YazarkenHata.buyukHarf:
        sesCal(5);
      case YazarkenHata.yanlis:
        sesCal(6);
      case null:
    }
  }

  Future<void> _opsiyonlar() async {
    final veri = _veri!;
    if (!await denetimOpsiyonlarAc(context, veri.ayarlar)) return;
    veri.uygula();
    await veri.ayarlariSakla();
  }

  Future<void> _genelTanimlar() async {
    final veri = _veri!;
    if (!await genelTanimlarAc(context, veri.ayarlar) || !mounted) return;
    setState(() {});
    await veri.ayarlariSakla();
  }

  /// İmlecin üzerindeki sözcüğü seçip verir; yoksa boş.
  String _imlecSozcugu() {
    final a = imlectekiSozcuk(_metin.text, _secim.start);
    if (a == null) return '';
    _metin.selection = TextSelection(baseOffset: a.bas, extentOffset: a.son);
    return _metin.text.substring(a.bas, a.son);
  }

  Future<void> _leb({required bool ingilizce}) async {
    final girdiler = ingilizce ? await SozlukDeposu.yukle() : null;
    if (!mounted) return;
    final secilen = await lebDemedenAc(
      context,
      ingilizce: ingilizce,
      sozcuk: _imlecSozcugu(),
      tamamla: girdiler == null
          ? _veri!.motor.tamamla
          : (onek) => [for (final i in SozlukDeposu.onekeGoreSuz(girdiler, onek)) girdiler[i].ingilizce],
    );
    if (secilen != null && mounted) _yerineKoy(secilen);
  }

  Future<void> _sozlukAc(Pencere pencere, Widget icerik) => win31IletisimAc<void>(
    context,
    baslik: pencere.baslik,
    icBoyut: pencere.boyut,
    konum: const Offset(42, 63),
    icerik: (_) => icerik,
  );

  void _esAnlamlilar() =>
      _sozlukAc(Pencere.esAnlamlilar, EsAnlamlilarPenceresi(ilkSozcuk: _imlecSozcugu(), onDegistir: _yerineKoy));

  void _turkceIngilizce() => _sozlukAc(Pencere.turkceIngilizce, TurkceIngilizcePenceresi(ilkSozcuk: _imlecSozcugu()));

  void _ingilizceTurkce() => _sozlukAc(Pencere.ingilizceTurkce, IngilizceTurkcePenceresi(ilkSozcuk: _imlecSozcugu()));

  void _istatistik() {
    final satir = _alan.currentState!.satirSayisi();
    metinIstatistikAc(
      context,
      MetinIstatistigi(_metin.text),
      sayfa: (satir.metin / satir.ekran).ceil(),
      satir: satir.metin,
    );
  }

  // ---- Menü ve tuşlar ----

  late final List<Menu> _menuler = [
    (
      ad: 'Dosya',
      ogeler: () => [
        MenuOgesi('&Yeni Dosya', _yeniDosya),
        MenuOgesi('Dosya &Açma', dosyaIslemleriVar ? _dosyaAc : null),
        MenuOgesi('Dosya &Kaydetme\tAlt+F8', dosyaIslemleriVar ? _kaydet : null),
        MenuOgesi('Başka &İsimle Kaydet', dosyaIslemleriVar ? _farkliKaydet : null),
        const MenuOgesi.ayirac(),
        MenuOgesi('Dosya &Birleştirme', dosyaIslemleriVar ? _dosyaBirlestir : null),
        const MenuOgesi.ayirac(),
        MenuOgesi('&Editör Çıkışı', _cik),
      ],
    ),
    (
      ad: 'Edit',
      ogeler: () {
        final secili = !_secim.isCollapsed;
        return [
          MenuOgesi('&İptal et\t^Z', _geriAl.value.canUndo ? _geriAl.undo : null),
          const MenuOgesi.ayirac(),
          MenuOgesi('&Kes\t^X', secili ? _kes : null),
          MenuOgesi('Kopyal&a\t^C', secili ? _kopyala : null),
          MenuOgesi('&Yapıştır\t^V', _panoDolu ? _yapistir : null),
          const MenuOgesi.ayirac(),
          MenuOgesi(
            '&Diske kaydet',
            secili && dosyaIslemleriVar ? () => dosyaFarkliYaz('$_isimsiz.txt', _baytlar(_seciliMetin)) : null,
          ),
          const MenuOgesi.ayirac(),
          MenuOgesi('&Büyük harf\t^Q', () => _harfCevir(buyukHarf)),
          MenuOgesi('Küçük &harf\t^W', () => _harfCevir(kucukHarf)),
          const MenuOgesi.ayirac(),
          MenuOgesi('&Tek paragraf yap', () => _paragraflaraUygula(tekParagrafYap)),
          MenuOgesi('&Paragraf sıralama', _paragrafSirala),
        ];
      },
    ),
    (
      ad: 'Bul',
      ogeler: () => [
        MenuOgesi('&Al ve bul  \tAlt+F3', _alVeBul),
        MenuOgesi('&Bul\tF3', () => _bulAc(degistirme: false)),
        MenuOgesi('&Değiştir\tF4', () => _bulAc(degistirme: true)),
      ],
    ),
    (
      ad: 'Metin',
      ogeler: () => [
        MenuOgesi('&Denetle\tF5', _denetle),
        MenuOgesi('&Sözlük kontrol\tSft+F5', _sozlukKontrol),
        const MenuOgesi.ayirac(),
        MenuOgesi('Denetim &Opsiyonlar', _opsiyonlar),
        MenuOgesi('K&ullanıcı sözlük', () => sozlukPenceresiAc(context, _veri!, _veri!.kullanici)),
        MenuOgesi('Ko&ntrol sözlük', () => sozlukPenceresiAc(context, _veri!, _veri!.kontrol)),
        const MenuOgesi.ayirac(),
        MenuOgesi('&Leb demeden (Türkçe)\tF6', () => _leb(ingilizce: false)),
        MenuOgesi('Le&b demeden (İngilizce)\tSft+F6', () => _leb(ingilizce: true)),
        MenuOgesi('&Eş Anlamlı kelimeler\tF7', _esAnlamlilar),
        const MenuOgesi.ayirac(),
        MenuOgesi('&Türkçe -> İngilizce\tF8', _turkceIngilizce),
        MenuOgesi('&İngilizce -> Türkçe\tSft+F8', _ingilizceTurkce),
        const MenuOgesi.ayirac(),
        MenuOgesi('&Metin İstatistik\tF9', _istatistik),
      ],
    ),
    (
      ad: 'Opsiyonlar',
      ogeler: () => [
        MenuOgesi('&Karakter Listesi', () => karakterListesiAc(context)),
        MenuOgesi('Klavye &Seçimi', () => klavyeSecimiAc(context)),
        MenuOgesi('&Genel tanımlar', _genelTanimlar),
      ],
    ),
    (
      ad: 'Yardım',
      ogeler: () => [
        MenuOgesi('&İçerik', () => yardimAc(context)),
        const MenuOgesi.ayirac(),
        MenuOgesi('&MoonStar', () => pencereAc(context, Pencere.hakkinda)),
      ],
    ),
  ];

  VoidCallback? _kisayol(LogicalKeyboardKey tus) {
    final klavye = HardwareKeyboard.instance;
    final shift = klavye.isShiftPressed, alt = klavye.isAltPressed, ctrl = klavye.isControlPressed;
    if (klavye.isMetaPressed) return null;
    if (ctrl) {
      return switch (tus) {
        LogicalKeyboardKey.keyZ => _geriAl.undo,
        LogicalKeyboardKey.keyX => _kes,
        LogicalKeyboardKey.keyC => _kopyala,
        LogicalKeyboardKey.keyV => _yapistir,
        LogicalKeyboardKey.keyQ => () => _harfCevir(buyukHarf),
        LogicalKeyboardKey.keyW => () => _harfCevir(kucukHarf),
        _ => null,
      };
    }
    return switch (tus) {
      LogicalKeyboardKey.f3 => alt ? _alVeBul : () => _bulAc(degistirme: false),
      LogicalKeyboardKey.f4 when !alt => () => _bulAc(degistirme: true),
      LogicalKeyboardKey.f5 => shift ? _sozlukKontrol : _denetle,
      LogicalKeyboardKey.f6 => () => _leb(ingilizce: shift),
      LogicalKeyboardKey.f7 => _esAnlamlilar,
      LogicalKeyboardKey.f8 when alt => dosyaIslemleriVar ? _kaydet : null,
      LogicalKeyboardKey.f8 => shift ? _ingilizceTurkce : _turkceIngilizce,
      LogicalKeyboardKey.f9 => _istatistik,
      LogicalKeyboardKey.f10 => () => _menu.currentState!.ac(),
      LogicalKeyboardKey.backspace when alt && defaultTargetPlatform != TargetPlatform.macOS => _geriAl.undo,
      // Tab odağı değiştirmez, metne girer: sıralama alanlarını ayırır.
      LogicalKeyboardKey.tab when !shift && !alt => () => _yerineKoy('\t'),
      _ => null,
    };
  }

  KeyEventResult _tus(FocusNode _, KeyEvent olay) {
    if (olay is KeyUpEvent || !_odak.hasFocus) return KeyEventResult.ignored;
    final islem = _kisayol(olay.logicalKey);
    if (islem == null) return KeyEventResult.ignored;
    islem();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final veri = _veri;
    if (veri == null) return const SizedBox.expand();
    final a = veri.ayarlar;
    return Focus(
      canRequestFocus: false,
      onKeyEvent: _tus,
      child: Win31MenuluAlan(
        key: _menu,
        menuler: _menuler,
        menuAciliyor: () async => _panoDolu = await Clipboard.hasStrings(),
        menuKapandi: _odak.requestFocus,
        child: Stack(
          children: [
            Positioned.fill(
              child: MetinAlani(
                key: _alan,
                belgeNo: _belgeNo,
                denetleyici: _metin,
                odak: _odak,
                geriAl: _geriAl,
                yazi: fontStili(ad: a.font, kalin: a.kalin, italik: a.italik, punto: a.punto),
                ikiYanaYasla: a.sagdanDuzenleme,
                heceleme: a.heceleme,
                paragrafIsareti: a.paragrafIsareti,
                degisti: _yazildi,
              ),
            ),
            if (_bul case final degistirme?)
              Positioned.fill(
                child: Win31IletisimKutusu(
                  key: ValueKey(degistirme),
                  baslik: degistirme ? 'Bul ve Değiştir' : 'Bul',
                  icBoyut: degistirme ? bulDegistirBoyutu : bulBoyutu,
                  konum: const Offset(80, 42),
                  onKapat: _bulKapat,
                  child: BulPenceresi(
                    degistirme: degistirme,
                    aranan: _aranan,
                    arananOdagi: _arananOdagi,
                    yeni: _yeni,
                    secenekler: _bulmaSecenekleri,
                    onSecenekler: (s) => setState(() => _bulmaSecenekleri = s),
                    onBul: _sonrakiniBul,
                    onDegistir: _degistirVeBul,
                    onHepsiniDegistir: _hepsiniDegistir,
                    onKapat: _bulKapat,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
