/// "Oyun Kelimeleri" penceresinin içeriği, DLG 2213: oyun sözcüklerinin hangi
/// sözlükten alınacağı. Seçim orijinaldeki gibi anında geçerli olur, pencere
/// nasıl kapatılırsa kapatılsın kalır.
library;

import 'package:flutter/widgets.dart';

import '../arayuz/pencere_dugmesi.dart';
import '../arayuz/radyo_dugmesi.dart';
import '../arayuz/uc_boyutlu_cerceve.dart';
import '../arayuz/win31.dart';
import '../oyun/oyun_sozcukleri.dart';

const oyunKelimeleriBoyutu = Size(120 * dluPiksel, 86 * dluPiksel);

class OyunKelimeleriPenceresi extends StatefulWidget {
  const OyunKelimeleriPenceresi({super.key});

  @override
  State<OyunKelimeleriPenceresi> createState() => _OyunKelimeleriPenceresiState();
}

class _OyunKelimeleriPenceresiState extends State<OyunKelimeleriPenceresi> {
  final _odaklar = [for (final _ in OyunKaynagi.values) FocusNode()];
  OyunKaynagi? _secili;

  @override
  void initState() {
    super.initState();
    oyunKaynaginiOku().then((kaynak) {
      if (!mounted) return;
      setState(() => _secili = kaynak);
      _odaklar[kaynak.index].requestFocus();
    });
  }

  @override
  void dispose() {
    for (final odak in _odaklar) {
      odak.dispose();
    }
    super.dispose();
  }

  void _sec(OyunKaynagi kaynak) {
    setState(() => _secili = kaynak);
    _odaklar[kaynak.index].requestFocus();
    oyunKaynaginiSakla(kaynak);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Kaynakta y -1 DLU; ekranda bir piksel yukarıda duruyor.
        Positioned(
          left: dlu(10),
          top: -1.0 * goruntuKatsayisi,
          child: UcBoyutluCerceve(baslik: '', genislik: dlu(102), yukseklik: dlu(57)),
        ),
        for (final (kaynak, y) in [(OyunKaynagi.anaSozluk, 19), (OyunKaynagi.kullaniciSozlugu, 33)])
          Positioned(
            left: dlu(20),
            top: dlu(y),
            width: dlu(84),
            height: dlu(12),
            child: RadyoDugmesi(
              key: Key(kaynak.dosya),
              yazi: kaynak.yazi,
              secili: _secili == kaynak,
              odak: _odaklar[kaynak.index],
              onSecildi: () => _sec(kaynak),
              onOkTusu: (yon) => _sec(OyunKaynagi.values[(kaynak.index + yon) % OyunKaynagi.values.length]),
            ),
          ),
        Positioned(
          left: dlu(46) + goruntuKatsayisi,
          top: dlu(62) + goruntuKatsayisi,
          width: 63.0 * goruntuKatsayisi,
          height: 39.0 * goruntuKatsayisi,
          child: PencereDugmesi(
            key: const Key('dugme501'),
            kaynakNo: 501,
            olcek: goruntuKatsayisi,
            onBasildi: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}
