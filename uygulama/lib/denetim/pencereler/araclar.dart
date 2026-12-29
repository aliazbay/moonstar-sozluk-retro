/// Leb Demeden (DLG 2207, 2208), Metin İstatistik (2215) ve Paragraf Sıralama
/// (2224).
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../arayuz/dlg.dart';
import '../../arayuz/win31.dart';
import '../../arayuz/win31_acilir_liste.dart';
import '../../arayuz/win31_iletisim.dart';
import '../../arayuz/win31_liste.dart';
import '../../arayuz/win31_metin_kutusu.dart';
import '../../dil/dil_tablolari.dart';
import '../../dil/metin_islemleri.dart';

/// [tamamla] yazılanla başlayan sözcükleri verir. Değiştir'e basılırsa seçilen
/// sözcük döner.
Future<String?> lebDemedenAc(
  BuildContext context, {
  required bool ingilizce,
  required String sozcuk,
  required List<String> Function(String) tamamla,
}) => win31IletisimAc<String>(
  context,
  baslik: ingilizce ? 'İngilizce Leb Demeden ...' : 'Türkçe Leb Demeden ...',
  icBoyut: const Size(131 * dluPiksel, 162 * dluPiksel),
  konum: const Offset(40, 60),
  icerik: (_) =>
      _LebDemeden(baslik: ingilizce ? 'İngilizce Sözcükler' : 'Türkçe Sözcükler', sozcuk: sozcuk, tamamla: tamamla),
);

class _LebDemeden extends StatefulWidget {
  const _LebDemeden({required this.baslik, required this.sozcuk, required this.tamamla});

  final String baslik;
  final String sozcuk;
  final List<String> Function(String) tamamla;

  @override
  State<_LebDemeden> createState() => _LebDemedenState();
}

class _LebDemedenState extends State<_LebDemeden> {
  late final _arama = TextEditingController(text: widget.sozcuk);
  final _kaydirma = ScrollController();
  late List<String> _sozcukler = _bul(widget.sozcuk);
  int _secili = 0;

  List<String> _bul(String onek) => onek.length < 2 ? const [] : widget.tamamla(onek);

  @override
  void dispose() {
    _arama.dispose();
    _kaydirma.dispose();
    super.dispose();
  }

  void _ara(String metin) {
    setState(() {
      _sozcukler = _bul(metin);
      _secili = 0;
    });
    if (_kaydirma.hasClients) _kaydirma.jumpTo(0);
  }

  void _gez(int yon) {
    if (_sozcukler.isEmpty) return;
    setState(() => _secili = (_secili + yon).clamp(0, _sozcukler.length - 1));
    listedeGoster(_kaydirma, _secili);
  }

  void _degistir() => Navigator.of(context).pop(_sozcukler[_secili]);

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
        dlgCerceve('Sözcük', 6, 4, 120, 24),
        dlgKonum(
          10,
          16,
          110,
          10,
          Win31MetinKutusu(genislik: dlu(110), yukseklik: dlu(10), denetleyici: _arama, degisti: _ara, enCokHarf: 30),
        ),
        dlgCerceve(widget.baslik, 6, 34, 120, 97),
        dlgKonum(
          10,
          47,
          112,
          85,
          Win31Liste(
            key: const Key('leb'),
            genislik: dlu(112),
            yukseklik: dlu(85),
            ogeSayisi: _sozcukler.length,
            ogeOlustur: (i) => _sozcukler[i],
            seciliIndeks: _sozcukler.isEmpty ? null : _secili,
            onSecildi: (i) => setState(() => _secili = i),
            onCiftTiklandi: (_) => _degistir(),
            kaydirmaKontrolcusu: _kaydirma,
          ),
        ),
        dlgDugme(501, 30, 136, onBasildi: () => Navigator.of(context).pop()),
        dlgDugme(516, 70, 136, onBasildi: _sozcukler.isEmpty ? null : _degistir),
      ],
    ),
  );
}

Future<void> metinIstatistikAc(BuildContext context, MetinIstatistigi i, {required int sayfa, required int satir}) =>
    win31IletisimAc<void>(
      context,
      baslik: 'Metin İstatistik',
      icBoyut: const Size(124 * dluPiksel, 112 * dluPiksel),
      konum: const Offset(95, 80),
      icerik: (context) => Stack(
        children: [
          for (final (n, (yazi, deger)) in [
            ('Toplam Sayfa', sayfa),
            ('Toplam Paragraf', i.paragraf),
            ('Toplam Satır', satir),
            ('Toplam Kelime', i.kelime),
            ('Toplam Harf', i.harf),
            ('Dosya Boyu', i.dosyaBoyu),
          ].indexed) ...[
            dlgYazi(yazi, 12, 13 + 10 * n, 60, 8),
            dlgYazi('$deger', 66, 13 + 10 * n, 48, 8, key: Key(yazi), hiza: TextAlign.right),
          ],
          dlgCerceve('', 6, 0, 68, 76),
          dlgCerceve('', 80, 0, 38, 76),
          dlgDugme(501, 46, 84, ilkOdak: true, onBasildi: () => Navigator.of(context).pop()),
        ],
      ),
    );

typedef SiralamaSecimi = ({int alan, String ayirac});

Future<SiralamaSecimi?> paragrafSiralamaAc(BuildContext context) => win31IletisimAc<SiralamaSecimi>(
  context,
  baslik: 'Paragraf Sıralama',
  icBoyut: const Size(110 * dluPiksel, 76 * dluPiksel),
  konum: const Offset(24, 60),
  icerik: (_) => const _ParagrafSiralama(),
);

class _ParagrafSiralama extends StatefulWidget {
  const _ParagrafSiralama();

  @override
  State<_ParagrafSiralama> createState() => _ParagrafSiralamaState();
}

class _ParagrafSiralamaState extends State<_ParagrafSiralama> {
  int _alan = 0, _ayirac = 0;

  void _tamam() => Navigator.of(context).pop((alan: _alan + 1, ayirac: siralamaAyiraclari[_ayirac]));

  @override
  Widget build(BuildContext context) => EnterIsler(
    onEnter: _tamam,
    child: Stack(
      children: [
        dlgYazi('Sıralama Alanı', 8, 10, 60, 9),
        dlgKonum(
          66,
          8,
          36,
          12,
          Win31AcilirListe(
            key: const Key('alan'),
            genislik: dlu(36),
            acikYukseklik: dlu(66),
            ogeler: [for (var i = 1; i <= 32; i++) '$i'],
            secili: _alan,
            onSecildi: (i) => setState(() => _alan = i),
            ilkOdak: true,
          ),
        ),
        dlgYazi('Sıralama Ayıraç', 8, 30, 60, 9),
        dlgKonum(
          66,
          28,
          36,
          12,
          Win31AcilirListe(
            key: const Key('ayirac'),
            genislik: dlu(36),
            acikYukseklik: dlu(50),
            ogeler: [for (final a in siralamaAyiraclari) a == '\t' ? 'TAB' : '<$a>'],
            secili: _ayirac,
            onSecildi: (i) => setState(() => _ayirac = i),
          ),
        ),
        dlgDugme(501, 19, 50, onBasildi: _tamam),
        dlgDugme(2, 59, 50, onBasildi: () => Navigator.of(context).pop()),
      ],
    ),
  );
}
