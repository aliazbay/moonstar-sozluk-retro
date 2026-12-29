/// "Kelime Oyunu" (Adam Asma) penceresi, DLG 2203. Konumlar cikti/arayuz.txt'den
/// (DLU); düğme resimleri, soluk görünüm ve odak sırası orijinal çalışırken
/// alınan piksellerden (referans/windows98/oyun-*.png).
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../arayuz/pencere_dugmesi.dart';
import '../arayuz/ses.dart';
import '../arayuz/uc_boyutlu_cerceve.dart';
import '../arayuz/win31.dart';
import '../arayuz/win31_iletisim.dart';
import '../oyun/adam_asma_oyunu.dart';
import '../oyun/oyun_sozcukleri.dart';
import 'oyun_kelimeleri_penceresi.dart';
import 'pencere_yonetimi.dart';

const adamAsmaBoyutu = Size(179 * dluPiksel, 217 * dluPiksel);

/// "Oyun Kelimeleri" penceresinin bu pencere içindeki yeri, orijinal piksel.
const _kelimelerKonumu = Offset(77, 120);

/// Harf düğmelerinin orijinal sırası: iki sütun, on beşer düğme.
const _dugmeSirasi = '$oyunHarfleri$soruIsareti';
const _sutunBoyu = 15;

class AdamAsmaPenceresi extends StatefulWidget {
  const AdamAsmaPenceresi({super.key, this.sozcukSec = oyunSozcuguSec});

  final Future<String> Function(OyunKaynagi kaynak) sozcukSec;

  @override
  State<AdamAsmaPenceresi> createState() => _AdamAsmaPenceresiState();
}

class _AdamAsmaPenceresiState extends State<AdamAsmaPenceresi> {
  final _oyun = AdamAsmaOyunu();
  final _baslaOdagi = FocusNode();
  final _iptalOdagi = FocusNode();

  /// Harfe basınca odak soluklaşan düğmeden buraya geçer; hiçbir düğme odaklı
  /// görünmez ama Enter ve Esc çalışmayı sürdürür.
  final _pencereOdagi = FocusNode(skipTraversal: true);

  bool _sozcukSeciliyor = false;
  bool _resimlerHazir = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resimlerHazir) return;
    _resimlerHazir = true;
    for (final ad in [for (var i = 0; i <= AdamAsmaOyunu.sonCizim; i++) '${7600 + i}', 'soluk_505', 'soluk_511']) {
      precacheImage(AssetImage('assets/bitmap/$ad.png'), context);
    }
  }

  @override
  void dispose() {
    _baslaOdagi.dispose();
    _iptalOdagi.dispose();
    _pencereOdagi.dispose();
    super.dispose();
  }

  void _oyna(OyunSesi Function() hamle) {
    late OyunSesi ses;
    setState(() => ses = hamle());
    sesCal(ses.no);
  }

  Future<void> _basla() async {
    if (_oyun.suruyor || _sozcukSeciliyor) return;
    _sozcukSeciliyor = true;
    final sozcuk = await widget.sozcukSec(await oyunKaynaginiOku());
    _sozcukSeciliyor = false;
    if (!mounted) return;
    _oyna(() => _oyun.basla(sozcuk));
    _iptalOdagi.requestFocus();
  }

  void _harfSec(String harf) {
    _oyna(() => _oyun.harfSec(harf));
    if (_oyun.suruyor) {
      _pencereOdagi.requestFocus();
    } else {
      // Başla ancak yeni çizimden sonra odak alabilir.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _baslaOdagi.requestFocus();
      });
    }
  }

  void _iptal() => pencereKapat(context);

  Future<void> _sozlukSec() => win31IletisimAc(
    context,
    baslik: 'Oyun Kelimeleri',
    icBoyut: oyunKelimeleriBoyutu,
    altBoyut: adamAsmaBoyutu,
    konum: _kelimelerKonumu,
    icerik: (_) => const OyunKelimeleriPenceresi(),
  );

  /// Odaktaki düğmenin kendi işlemediği tuşlar. Orijinalde Enter oyun yokken
  /// başlatır, oyun sürerken pencereyi kapatır; harfler klavyeden basılmaz.
  KeyEventResult _tus(FocusNode _, KeyEvent olay) {
    if (olay is! KeyDownEvent) return KeyEventResult.ignored;
    if (olay.logicalKey == LogicalKeyboardKey.escape) {
      _iptal();
    } else if (olay.logicalKey == LogicalKeyboardKey.enter) {
      _oyun.suruyor ? _iptal() : _basla();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Widget _konum(num x, num y, num en, num boy, Widget child) =>
      Positioned(left: dlu(x), top: dlu(y), width: dlu(en), height: dlu(boy), child: child);

  Widget _cerceve(double x, double y, double en, double boy, {String baslik = ''}) =>
      _konum(x, y, en, boy, UcBoyutluCerceve(baslik: baslik, genislik: dlu(en), yukseklik: dlu(boy)));

  Widget _resim(String ad, num x, num y, double en, double boy) => Positioned(
    left: dlu(x),
    top: dlu(y),
    width: en * goruntuKatsayisi,
    height: boy * goruntuKatsayisi,
    child: Image.asset(
      'assets/bitmap/$ad.png',
      key: ad.startsWith('76') ? const Key('daragaci') : null,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.none,
      gaplessPlayback: true,
    ),
  );

  /// Kutuda ortalı, en fazla bir satırlık yazı.
  Widget _yazi(String yazi, Key anahtar, num x, num y, num en) => _konum(
    x,
    y,
    en,
    satirYuksekligiDlu,
    Center(
      child: Text(
        yazi,
        key: anahtar,
        style: win31YaziStili,
        strutStyle: win31Satir,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
      ),
    ),
  );

  /// Düğme resmi kontrolün bir piksel içinde durur; o bir piksel, varsayılan
  /// düğme soluklaşınca siyah çerçeve olur.
  Widget _dugme(num x, num y, double en, double boy, PencereDugmesi dugme, {bool cerceveli = false}) => Positioned(
    left: dlu(x),
    top: dlu(y),
    width: (en + 2) * goruntuKatsayisi,
    height: (boy + 2) * goruntuKatsayisi,
    child: DecoratedBox(
      decoration: BoxDecoration(border: cerceveli ? Border.fromBorderSide(win31Cizgi(renkKaraKenar)) : null),
      child: Padding(padding: const EdgeInsets.all(1.0 * goruntuKatsayisi), child: dugme),
    ),
  );

  Widget _harfDugmesi(int sira) {
    final harf = _dugmeSirasi[sira];
    return _dugme(
      sira < _sutunBoyu ? 11 : 24,
      11 + 13 * (sira % _sutunBoyu),
      25,
      25,
      PencereDugmesi(
        key: Key('harf$harf'),
        kaynakNo: 800 + sira,
        olcek: goruntuKatsayisi,
        etkin: _oyun.harfEtkin(harf),
        solukResim: 'soluk_harf',
        odakResmiVar: false,
        onBasildi: () => _harfSec(harf),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final suruyor = _oyun.suruyor;
    return Focus(
      focusNode: _pencereOdagi,
      onKeyEvent: _tus,
      child: SizedBox(
        width: adamAsmaBoyutu.width * goruntuKatsayisi,
        height: adamAsmaBoyutu.height * goruntuKatsayisi,
        child: Stack(
          children: [
            _cerceve(48, 1, 124, 53),
            _cerceve(10, 1, 29, 206),
            _cerceve(48, 60, 29, 51),
            _cerceve(48, 151, 122, 29),
            _cerceve(120, 59, 50, 32, baslik: 'Puan'),
            _resim('7400_oyun', 50, 12, 240, 80),
            _resim('7401_oyun', 120, 100, 100, 100),
            _resim('${7600 + _oyun.cizim}', 50, 71, 52, 76),
            _yazi('${_oyun.puan}', const Key('puan'), 132, 75, 25),
            _yazi(_oyun.gorunenSozcuk, const Key('sozcuk'), 54, 166, 110),
            for (var i = 0; i < _dugmeSirasi.length; i++) _harfDugmesi(i),
            _dugme(
              55,
              187,
              63,
              39,
              PencereDugmesi(
                key: const Key('dugme511'),
                kaynakNo: 511,
                olcek: goruntuKatsayisi,
                etkin: !suruyor,
                solukResim: 'soluk_511',
                onBasildi: _sozlukSec,
              ),
            ),
            _dugme(
              95,
              187,
              63,
              39,
              cerceveli: suruyor,
              PencereDugmesi(
                key: const Key('dugme505'),
                kaynakNo: 505,
                olcek: goruntuKatsayisi,
                ilkOdak: true,
                odak: _baslaOdagi,
                etkin: !suruyor,
                solukResim: 'soluk_505',
                onBasildi: _basla,
              ),
            ),
            _dugme(
              135,
              187,
              63,
              39,
              PencereDugmesi(
                key: const Key('dugme2'),
                kaynakNo: 2,
                olcek: goruntuKatsayisi,
                odak: _iptalOdagi,
                onBasildi: _iptal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
