/// DLG 2200 ve 2201'in ortak yerleşimi: iki sözlük penceresi yalnız çerçeve
/// başlıklarında ayrılıyor (cikti/arayuz.txt satır 94-113).
library;

import 'package:flutter/widgets.dart';

import '../arayuz/pencere_dugmesi.dart';
import '../arayuz/uc_boyutlu_cerceve.dart';
import '../arayuz/win31.dart';
import '../arayuz/win31_liste.dart';
import '../arayuz/win31_metin_kutusu.dart';

const sozlukBoyutu = Size(199.0 * dluPiksel, 173.0 * dluPiksel);

class SozlukListesi {
  const SozlukListesi({
    required this.ogeSayisi,
    required this.oge,
    required this.secili,
    required this.onSecildi,
    required this.kaydirma,
  });

  final int ogeSayisi;
  final String Function(int) oge;
  final int? secili;
  final ValueChanged<int> onSecildi;
  final ScrollController kaydirma;
}

class SozlukYerlesimi extends StatelessWidget {
  const SozlukYerlesimi({
    super.key,
    required String this.solBaslik,
    required String this.sagBaslik,
    required String this.altBaslik,
    required TextEditingController this.aramaDenetleyici,
    required ValueChanged<String> this.aramaDegisti,
    required SozlukListesi this.sol,
    required SozlukListesi this.sag,
    required String this.altMetin,
    required VoidCallback this.onTamam,
  });

  /// Veri yüklenirken.
  const SozlukYerlesimi.bos({super.key})
    : solBaslik = null,
      sagBaslik = null,
      altBaslik = null,
      aramaDenetleyici = null,
      aramaDegisti = null,
      sol = null,
      sag = null,
      altMetin = null,
      onTamam = null;

  final String? solBaslik, sagBaslik, altBaslik, altMetin;
  final TextEditingController? aramaDenetleyici;
  final ValueChanged<String>? aramaDegisti;
  final SozlukListesi? sol, sag;
  final VoidCallback? onTamam;

  Widget _konum(double x, double y, double en, double boy, Widget child) =>
      Positioned(left: dlu(x), top: dlu(y), width: dlu(en), height: dlu(boy), child: child);

  Widget _cerceve(String baslik, double x, double y, double en, double boy) =>
      _konum(x, y, en, boy, UcBoyutluCerceve(baslik: baslik, genislik: dlu(en), yukseklik: dlu(boy)));

  Widget _liste(String ad, SozlukListesi liste, double x) => _konum(
    x,
    46,
    80,
    92,
    Win31Liste(
      key: Key(ad),
      genislik: dlu(80),
      yukseklik: dlu(92),
      ogeSayisi: liste.ogeSayisi,
      ogeOlustur: liste.oge,
      seciliIndeks: liste.secili,
      onSecildi: liste.onSecildi,
      kaydirmaKontrolcusu: liste.kaydirma,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: sozlukBoyutu.width * goruntuKatsayisi,
      height: sozlukBoyutu.height * goruntuKatsayisi,
      child: sol == null
          ? null
          : Stack(
              children: [
                Container(color: renkZemin),
                _cerceve('Sözcük', 6, 4, 140, 24),
                _konum(
                  10,
                  16,
                  131,
                  12,
                  Win31MetinKutusu(
                    genislik: dlu(131),
                    yukseklik: dlu(12),
                    denetleyici: aramaDenetleyici!,
                    degisti: aramaDegisti!,
                  ),
                ),
                _cerceve(solBaslik!, 6, 33, 88, 105),
                _cerceve(sagBaslik!, 105, 33, 88, 105),
                _cerceve(altBaslik!, 6, 141, 187, 24),
                _konum(
                  160,
                  8,
                  32,
                  20,
                  // Düğme resmi kontrolün bir piksel içinde durur.
                  Padding(
                    padding: const EdgeInsets.only(left: 1.0 * goruntuKatsayisi, top: 1.0 * goruntuKatsayisi),
                    child: PencereDugmesi(
                      key: const Key('dugme501'),
                      kaynakNo: 501,
                      olcek: goruntuKatsayisi,
                      onBasildi: onTamam!,
                    ),
                  ),
                ),
                _liste('solListe', sol!, 10),
                _liste('sagListe', sag!, 109),
                _konum(
                  10,
                  153,
                  172,
                  8,
                  Text(
                    altMetin!,
                    key: const Key('seciliKarsilik'),
                    style: win31YaziStili,
                    strutStyle: win31Satir,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                  ),
                ),
              ],
            ),
    );
  }
}
