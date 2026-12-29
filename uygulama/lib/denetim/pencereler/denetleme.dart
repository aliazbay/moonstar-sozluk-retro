/// Denetle'nin (F5) durduğu yerde açılan pencereler: DLG 2217 ve 2218.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../arayuz/dlg.dart';
import '../../arayuz/win31.dart';
import '../../arayuz/win31_liste.dart';
import '../../dil/dil_motoru.dart';
import '../../dil/metin_denetimi.dart';

enum DenetimKarari { degistir, devam, dur, sozluk }

typedef DenetimYaniti = ({DenetimKarari karar, String yeni});

const hataliSozcukBoyutu = Size(184 * dluPiksel, 138 * dluPiksel);
const noktalamaHatasiBoyutu = Size(142 * dluPiksel, 71 * dluPiksel);

void _yanitla(BuildContext context, DenetimKarari karar, [String yeni = '']) =>
    Navigator.of(context).pop<DenetimYaniti>((karar: karar, yeni: yeni));

/// DLG 2217 'Hatalı veya Bilinmeyen Sözcük'
class HataliSozcukPenceresi extends StatefulWidget {
  const HataliSozcukPenceresi({super.key, required this.hata});

  final HataliSozcuk hata;

  @override
  State<HataliSozcukPenceresi> createState() => _HataliSozcukPenceresiState();
}

class _HataliSozcukPenceresiState extends State<HataliSozcukPenceresi> {
  final _kaydirma = ScrollController();
  late final List<String> _oneriler;
  int? _secili;

  /// Orijinalde listeyi Windows sıralıyor, önceden seçilen ise sıralanmamış
  /// yerine göre bulunduğu için başka bir satır seçili geliyordu. Burada
  /// programın hesapladığı öneri seçilir.
  @override
  void initState() {
    super.initState();
    final o = widget.hata.oneriler;
    _oneriler = DilMotoru.turkceSirala(o.liste);
    if (_oneriler.isEmpty) return;
    _secili = _oneriler.indexOf(o.liste[o.secili]);
    WidgetsBinding.instance.addPostFrameCallback((_) => listedeGoster(_kaydirma, _secili!));
  }

  @override
  void dispose() {
    _kaydirma.dispose();
    super.dispose();
  }

  void _sec(int i) {
    if (i < 0 || i >= _oneriler.length) return;
    setState(() => _secili = i);
    listedeGoster(_kaydirma, i);
  }

  void _degistir() => _yanitla(context, DenetimKarari.degistir, _oneriler[_secili!]);
  void _devam() => _yanitla(context, DenetimKarari.devam);

  KeyEventResult _tus(FocusNode _, KeyEvent olay) {
    if (olay is KeyUpEvent || _secili == null) return KeyEventResult.ignored;
    if (olay.logicalKey == LogicalKeyboardKey.arrowDown) {
      _sec(_secili! + 1);
    } else if (olay.logicalKey == LogicalKeyboardKey.arrowUp) {
      _sec(_secili! - 1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: _tus,
    child: EnterIsler(
      onEnter: _secili == null ? _devam : _degistir,
      child: Stack(
        children: [
          dlgCerceve('', 7, -3, 171, 25),
          dlgYazi(widget.hata.yazilis, 12, 11, 163, 8, key: const Key('hatali')),
          dlgCerceve('Öneriler', 7, 25, 171, 82),
          dlgKonum(
            11,
            39,
            163,
            64,
            Win31Liste(
              genislik: dlu(163),
              yukseklik: dlu(64),
              ogeSayisi: _oneriler.length,
              ogeOlustur: (i) => _oneriler[i],
              seciliIndeks: _secili,
              onSecildi: _sec,
              onCiftTiklandi: (_) => _degistir(),
              kaydirmaKontrolcusu: _kaydirma,
            ),
          ),
          dlgDugme(511, 16, 112, onBasildi: () => _yanitla(context, DenetimKarari.sozluk)),
          dlgDugme(516, 56, 112, ilkOdak: _secili != null, onBasildi: _secili == null ? null : _degistir),
          dlgDugme(513, 96, 112, ilkOdak: _secili == null, onBasildi: _devam),
          dlgDugme(512, 136, 112, onBasildi: () => _yanitla(context, DenetimKarari.dur)),
        ],
      ),
    ),
  );
}

/// DLG 2218 'Noktalama Hatası'
class NoktalamaHatasiPenceresi extends StatelessWidget {
  const NoktalamaHatasiPenceresi({super.key, required this.hata});

  final NoktalamaHatasi hata;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      dlgCerceve('', 5, -3, 133, 22),
      dlgCerceve('', 5, 18, 133, 22),
      dlgDugme(516, 15, 46, ilkOdak: true, onBasildi: () => _yanitla(context, DenetimKarari.degistir)),
      dlgDugme(513, 55, 46, onBasildi: () => _yanitla(context, DenetimKarari.devam)),
      dlgDugme(512, 95, 46, onBasildi: () => _yanitla(context, DenetimKarari.dur)),
      dlgYazi(hata.hatali, 10, 9, 122, 8),
      dlgYazi(hata.dogru, 10, 30, 122, 8),
    ],
  );
}
