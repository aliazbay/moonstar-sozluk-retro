/// Kullanıcı ve kontrol sözlükleri: DLG 2209 ve ondan açılan 2210-2212.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../arayuz/dlg.dart';
import '../../arayuz/radyo_dugmesi.dart';
import '../../arayuz/win31.dart';
import '../../arayuz/win31_iletisim.dart';
import '../../arayuz/win31_liste.dart';
import '../../dil/dil_motoru.dart';
import '../../dil/metin_islemleri.dart';
import '../denetim_verisi.dart';
import 'mesaj.dart';

/// [sozcuk] verilirse (denetim penceresindeki Sözlük düğmesi) hemen ekleme
/// penceresi açılır. Kapanırken kaydedilmemiş değişiklik sorulur.
Future<void> sozlukPenceresiAc(BuildContext context, DenetimVerisi veri, AcikSozluk sozluk, {String? sozcuk}) async {
  await win31IletisimAc<void>(
    context,
    baslik: identical(sozluk, veri.kontrol) ? 'Kontrol Sözlük' : 'Kullanıcı Sözlük',
    icBoyut: const Size(195 * dluPiksel, 141 * dluPiksel),
    konum: const Offset(40, 60),
    icerik: (_) => _SozlukPenceresi(veri: veri, sozluk: sozluk, sozcuk: sozcuk),
  );
  if (context.mounted) await _degisiklikSor(context, veri, sozluk);
}

Future<void> _degisiklikSor(BuildContext context, DenetimVerisi veri, AcikSozluk sozluk) async {
  if (!sozluk.degisti || await sozlukKayitSorusu(context) != evet) return;
  if (context.mounted) await _kaydet(context, veri, sozluk);
}

Future<void> _kaydet(BuildContext context, DenetimVerisi veri, AcikSozluk sozluk) async {
  if (sozluk.ad.isEmpty) {
    final adlar = await veri.sozlukAdlari();
    if (!context.mounted) return;
    final ad = await _adSor(context, adlar);
    if (ad == null || !context.mounted) return;
    if (adlar.contains(ad) && await uzerineYazmaSorusu(context, ad) != evet) return;
    sozluk.ad = ad;
  }
  await veri.sozlukKaydet(sozluk);
}

/// DLG 2209
class _SozlukPenceresi extends StatefulWidget {
  const _SozlukPenceresi({required this.veri, required this.sozluk, this.sozcuk});

  final DenetimVerisi veri;
  final AcikSozluk sozluk;
  final String? sozcuk;

  @override
  State<_SozlukPenceresi> createState() => _SozlukPenceresiState();
}

class _SozlukPenceresiState extends State<_SozlukPenceresi> {
  final _arama = TextEditingController();
  final _kaydirma = ScrollController();
  List<(String, int)> _ogeler = const [];
  int? _secili;

  AcikSozluk get _sozluk => widget.sozluk;
  DilMotoru get _motor => widget.veri.motor;

  @override
  void initState() {
    super.initState();
    _listele(0);
    if (widget.sozcuk case final sozcuk?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ekle(sozcuk));
    }
  }

  @override
  void dispose() {
    _arama.dispose();
    _kaydirma.dispose();
    super.dispose();
  }

  void _listele(int secilecek) {
    _ogeler = _motor.sozlukOgeleri(_sozluk.kayitlar);
    _secili = _ogeler.isEmpty ? null : secilecek.clamp(0, _ogeler.length - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_secili != null) listedeGoster(_kaydirma, _secili!);
    });
  }

  /// Yazılanla başlayan ilk sözcük seçilir.
  void _ara(String metin) {
    final onek = kucukHarf(metin);
    final yer = _ogeler.indexWhere((o) => kucukHarf(o.$1).startsWith(onek));
    if (metin.isEmpty || yer < 0) return;
    setState(() => _secili = yer);
    listedeGoster(_kaydirma, yer);
  }

  void _gez(int yon) {
    final yer = (_secili ?? 0) + yon;
    if (yer < 0 || yer >= _ogeler.length) return;
    setState(() => _secili = yer);
    listedeGoster(_kaydirma, yer);
  }

  Future<void> _ekle(String sozcuk) async {
    final yer = await win31IletisimAc<int>(
      context,
      baslik: 'Yeni Kelime Ekleme',
      icBoyut: const Size(166 * dluPiksel, 128 * dluPiksel),
      konum: const Offset(70, 80),
      icerik: (_) => _KelimeEkleme(motor: _motor, kayitlar: _sozluk.kayitlar, sozcuk: sozcuk),
    );
    if (yer == null || !mounted) return;
    setState(() {
      _sozluk.degisti = true;
      _arama.clear();
      _listele(_motor.sozlukOgeleri(_sozluk.kayitlar).indexWhere((o) => o.$2 == yer));
    });
  }

  void _sil() => setState(() {
    _motor.sozcukSil(_sozluk.kayitlar, _ogeler[_secili!].$2);
    _sozluk.degisti = true;
    _listele(_secili!);
  });

  Future<void> _kayit() async {
    await _kaydet(context, widget.veri, _sozluk);
    if (mounted) setState(() {});
  }

  Future<void> _ac() async {
    await _degisiklikSor(context, widget.veri, _sozluk);
    final adlar = await widget.veri.sozlukAdlari();
    if (!mounted) return;
    final ad = await _adSor(context, adlar);
    if (ad == null) return;
    await widget.veri.sozlukAc(_sozluk, ad);
    if (mounted) setState(() => _listele(0));
  }

  void _tamam() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: (_, olay) {
      if (olay is KeyUpEvent) return KeyEventResult.ignored;
      if (olay.logicalKey == LogicalKeyboardKey.arrowDown) {
        _gez(1);
      } else if (olay.logicalKey == LogicalKeyboardKey.arrowUp) {
        _gez(-1);
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    },
    child: Stack(
      children: [
        dlgMetinKutusu(7, 33, 181, 12, denetleyici: _arama, degisti: _ara, enCokHarf: 23, zemin: renkZemin),
        dlgCerceve('', 6, 40, 183, 73),
        dlgKonum(
          10,
          53,
          175,
          59,
          Win31Liste(
            key: const Key('sozluk'),
            genislik: dlu(175),
            yukseklik: dlu(59),
            ogeSayisi: _ogeler.length,
            ogeOlustur: (i) => _ogeler[i].$1,
            seciliIndeks: _secili,
            onSecildi: (i) => setState(() => _secili = i),
            kaydirmaKontrolcusu: _kaydirma,
          ),
        ),
        dlgDugme(507, 7, 117, onBasildi: () => _ekle(_arama.text)),
        dlgDugme(508, 44, 117, onBasildi: _secili == null ? null : _sil),
        dlgDugme(509, 83, 117, onBasildi: _sozluk.degisti ? _kayit : null),
        dlgDugme(510, 120, 117, onBasildi: _ac),
        dlgDugme(501, 158, 117, onBasildi: _tamam),
        dlgCerceve('Sözlük İsmi', 7, 4, 86, 24),
        dlgYazi(_sozluk.ad, 14, 16, 70, 8, key: const Key('sozlukIsmi')),
        dlgCerceve('Toplam', 99, 4, 52, 24),
        dlgCerceve('Tip', 156, 4, 32, 24),
        dlgYazi('${_ogeler.length}', 106, 16, 40, 8, key: const Key('toplam')),
        dlgYazi(
          _secili == null ? '' : _motor.tipi(_sozluk.kayitlar[_ogeler[_secili!].$2]).kisaAd,
          163,
          16,
          24,
          8,
          key: const Key('tip'),
        ),
      ],
    ),
  );
}

/// DLG 2210. Listedekilerden biri ya da yeni bir ad; vazgeçilirse null.
Future<String?> _adSor(BuildContext context, List<String> adlar) => win31IletisimAc<String>(
  context,
  baslik: 'Kullanıcı Sözlük Değiştirme',
  icBoyut: const Size(120 * dluPiksel, 87 * dluPiksel),
  konum: const Offset(110, 100),
  icerik: (_) => _SozlukAdi(adlar),
);

class _SozlukAdi extends StatefulWidget {
  const _SozlukAdi(this.adlar);

  final List<String> adlar;

  @override
  State<_SozlukAdi> createState() => _SozlukAdiState();
}

class _SozlukAdiState extends State<_SozlukAdi> {
  final _ad = TextEditingController();
  final _kaydirma = ScrollController();
  int? _secili;

  @override
  void dispose() {
    _ad.dispose();
    _kaydirma.dispose();
    super.dispose();
  }

  /// Büyük/küçük harfi farklı yazılan ad aynı sözlüktür (dosya adları gibi).
  void _tamam() {
    final yazilan = _ad.text;
    if (yazilan.isEmpty) return;
    Navigator.of(context)
        .pop(widget.adlar.firstWhere((ad) => buyukHarf(ad) == buyukHarf(yazilan), orElse: () => yazilan));
  }

  void _sec(int i) {
    setState(() => _secili = i);
    _ad.text = widget.adlar[i];
  }

  @override
  Widget build(BuildContext context) => EnterIsler(
    onEnter: _tamam,
    child: Stack(
      children: [
        dlgKonum(
          6,
          24,
          68,
          55,
          Win31Liste(
            key: const Key('sozlukler'),
            genislik: dlu(68),
            yukseklik: dlu(55),
            ogeSayisi: widget.adlar.length,
            ogeOlustur: (i) => widget.adlar[i],
            seciliIndeks: _secili,
            onSecildi: _sec,
            onCiftTiklandi: (_) => _tamam(),
            kaydirmaKontrolcusu: _kaydirma,
          ),
        ),
        dlgDugme(501, 81, 28, onBasildi: _tamam),
        dlgDugme(2, 81, 58, onBasildi: () => Navigator.of(context).pop()),
        dlgMetinKutusu(
          6,
          5,
          68,
          12,
          denetleyici: _ad,
          degisti: (_) {},
          enCokHarf: 8,
          // Ad dosya adı olur.
          suzgecler: [FilteringTextInputFormatter.allow(RegExp('[0-9A-Za-zÇĞİÖŞÜçğıöşü_-]'))],
          zemin: renkZemin,
        ),
      ],
    ),
  );
}

/// DLG 2211. Eklenen kaydın yeriyle kapanır.
class _KelimeEkleme extends StatefulWidget {
  const _KelimeEkleme({required this.motor, required this.kayitlar, required this.sozcuk});

  final DilMotoru motor;
  final List<SozlukKaydi> kayitlar;
  final String sozcuk;

  @override
  State<_KelimeEkleme> createState() => _KelimeEklemeState();
}

class _KelimeEklemeState extends State<_KelimeEkleme> {
  late final _sozcuk = TextEditingController(text: widget.sozcuk);
  final _odaklar = [for (final _ in SozcukTipi.values) FocusNode()];
  var _tip = SozcukTipi.cinsIsim;

  static const _yazilar = {
    SozcukTipi.cinsIsim: 'Cins İsim',
    SozcukTipi.ozelIsimCanli: 'Özel İsim (canlı) ',
    SozcukTipi.ozelIsimCansiz: 'Özel İsim (cansız)',
    SozcukTipi.fiil: 'Fiil',
    SozcukTipi.kisaltma: 'Kısaltma',
    SozcukTipi.noktaliKisaltma: 'Kısaltma (.)',
  };

  @override
  void dispose() {
    _sozcuk.dispose();
    for (final odak in _odaklar) {
      odak.dispose();
    }
    super.dispose();
  }

  void _sec(SozcukTipi tip) {
    setState(() => _tip = tip);
    _odaklar[tip.index].requestFocus();
  }

  /// Sözcük geçersizse ya da sözlükte zaten varsa pencere açık kalır.
  Future<void> _tamam() async {
    final metin = _sozcuk.text;
    if (!KullaniciSozlugu.eklenebilir(metin)) return;
    var ek = 0;
    var yumusar = false;
    if (widget.motor.ekSorusu(metin, _tip) case final soru?) {
      final secilen = await win31IletisimAc<int>(
        context,
        baslik: 'Türkçe Ses Uyumu',
        icBoyut: const Size(138 * dluPiksel, 142 * dluPiksel),
        konum: const Offset(110, 90),
        icerik: (_) => _SesUyumu(soru),
      );
      if (secilen == null || !mounted) return;
      ek = secilen;
      if (soru.yumusamis case final yazilislar?) {
        final yanit = await yumusamaSorusu(context, yazilislar);
        if (yanit != evet && yanit != hayir || !mounted) return;
        yumusar = yanit == evet;
      }
    }
    final yer = widget.motor.sozcukEkle(widget.kayitlar, metin, _tip, ek: ek, yumusar: yumusar);
    if (yer >= 0) Navigator.of(context).pop(yer);
  }

  @override
  Widget build(BuildContext context) => EnterIsler(
    onEnter: _tamam,
    child: Stack(
      children: [
        dlgMetinKutusu(
          8,
          10,
          152,
          12,
          key: const Key('yeniKelime'),
          denetleyici: _sozcuk,
          degisti: (_) {},
          enCokHarf: 23,
          zemin: renkZemin,
        ),
        dlgCerceve('Sözcük Tipleri', 8, 32, 108, 90),
        dlgDugme(501, 126, 67, onBasildi: _tamam),
        dlgDugme(2, 126, 93, onBasildi: () => Navigator.of(context).pop()),
        for (final tip in SozcukTipi.values)
          dlgKonum(
            14,
            47 + 12 * tip.index,
            100,
            12,
            RadyoDugmesi(
              key: Key(tip.kisaAd),
              yazi: '${tip.kisaAd} ${_yazilar[tip]}',
              secili: _tip == tip,
              odak: _odaklar[tip.index],
              onSecildi: () => _sec(tip),
              onOkTusu: (yon) => _sec(SozcukTipi.values[(tip.index + yon) % SozcukTipi.values.length]),
            ),
          ),
      ],
    ),
  );
}

/// DLG 2212: sözcüğün ek almış on iki örneğinden doğru olanı.
class _SesUyumu extends StatefulWidget {
  const _SesUyumu(this.soru);

  final EkSorusu soru;

  @override
  State<_SesUyumu> createState() => _SesUyumuState();
}

class _SesUyumuState extends State<_SesUyumu> {
  final _kaydirma = ScrollController();
  late int _secili = widget.soru.secili;

  @override
  void dispose() {
    _kaydirma.dispose();
    super.dispose();
  }

  void _tamam() => Navigator.of(context).pop(_secili);

  void _gez(int yon) => setState(() => _secili = (_secili + yon).clamp(0, widget.soru.ornekler.length - 1));

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: (_, olay) {
      if (olay is KeyUpEvent) return KeyEventResult.ignored;
      if (olay.logicalKey == LogicalKeyboardKey.arrowDown) {
        _gez(1);
      } else if (olay.logicalKey == LogicalKeyboardKey.arrowUp) {
        _gez(-1);
      } else {
        return KeyEventResult.ignored;
      }
      return KeyEventResult.handled;
    },
    child: EnterIsler(
      onEnter: _tamam,
      child: Stack(
        children: [
          dlgCerceve('', 7, -4, 125, 112),
          dlgKonum(
            11,
            9,
            117,
            102,
            Win31Liste(
              key: const Key('sesUyumu'),
              genislik: dlu(117),
              yukseklik: dlu(102),
              ogeSayisi: widget.soru.ornekler.length,
              ogeOlustur: (i) => widget.soru.ornekler[i],
              seciliIndeks: _secili,
              onSecildi: (i) => setState(() => _secili = i),
              onCiftTiklandi: (_) => _tamam(),
              kaydirmaKontrolcusu: _kaydirma,
            ),
          ),
          dlgDugme(501, 31, 115, ilkOdak: true, onBasildi: _tamam),
          dlgDugme(2, 75, 115, onBasildi: () => Navigator.of(context).pop()),
        ],
      ),
    ),
  );
}
