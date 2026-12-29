/// Bul (DLG 1) ve Bul ve Değiştir (DLG 3). İkisi de editörü bekletmez: açıkken
/// metin düzenlenebilir.
library;

import 'package:flutter/widgets.dart';

import '../../arayuz/dlg.dart';
import '../../arayuz/radyo_dugmesi.dart';
import '../../arayuz/win31.dart';
import '../../dil/metin_islemleri.dart';

const bulBoyutu = Size(184 * dluPiksel, 70 * dluPiksel);
const bulDegistirBoyutu = Size(184 * dluPiksel, 110 * dluPiksel);

const _enCokHarf = 63;

class BulPenceresi extends StatefulWidget {
  const BulPenceresi({
    super.key,
    required this.degistirme,
    required this.aranan,
    required this.arananOdagi,
    required this.yeni,
    required this.secenekler,
    required this.onSecenekler,
    required this.onBul,
    required this.onDegistir,
    required this.onHepsiniDegistir,
    required this.onKapat,
  });

  /// DLG 3 mü?
  final bool degistirme;
  final TextEditingController aranan, yeni;

  /// Editör beklemediği için odak ondadır; kutuya açan geçirir.
  final FocusNode arananOdagi;
  final BulmaSecenekleri secenekler;
  final ValueChanged<BulmaSecenekleri> onSecenekler;
  final VoidCallback onBul, onDegistir, onHepsiniDegistir, onKapat;

  @override
  State<BulPenceresi> createState() => _BulPenceresiState();
}

class _BulPenceresiState extends State<BulPenceresi> {
  final _odaklar = [for (var i = 0; i < 3; i++) FocusNode()];

  @override
  void dispose() {
    for (final odak in _odaklar) {
      odak.dispose();
    }
    super.dispose();
  }

  /// Radyo resimli ama her biri kendi başına açılıp kapanıyor.
  Widget _secenek(int no, String yazi, int y, bool secili, BulmaSecenekleri degisen) => dlgKonum(
    8,
    y,
    110,
    12,
    RadyoDugmesi(
      key: Key(yazi),
      yazi: yazi,
      secili: secili,
      odak: _odaklar[no],
      onSecildi: () => widget.onSecenekler(degisen),
      onOkTusu: (_) {},
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = widget.secenekler;
    BulmaSecenekleri degis({bool? tek, bool? buyuk, bool? gibi}) => BulmaSecenekleri(
      tekKelime: tek ?? s.tekKelime,
      buyukKucuk: buyuk ?? s.buyukKucuk,
      buldugunGibi: gibi ?? s.buldugunGibi,
    );
    return ListenableBuilder(
      listenable: widget.aranan,
      builder: (context, _) {
        VoidCallback? doluysa(VoidCallback f) => widget.aranan.text.isEmpty ? null : f;
        final secenekUstu = widget.degistirme ? 68 : 41;
        return EnterIsler(
          onEnter: doluysa(widget.onBul) ?? () {},
          child: Stack(
            children: [
              dlgCerceve('Bulunacak', 4, 2, 136, 26),
              dlgMetinKutusu(
                8,
                14,
                128,
                12,
                key: const Key('aranan'),
                denetleyici: widget.aranan,
                odak: widget.arananOdagi,
                degisti: (_) {},
                enCokHarf: _enCokHarf,
              ),
              if (widget.degistirme) ...[
                dlgCerceve('Yerine konacak', 4, 29, 136, 26),
                dlgMetinKutusu(
                  8,
                  41,
                  128,
                  12,
                  key: const Key('yeni'),
                  denetleyici: widget.yeni,
                  degisti: (_) {},
                  enCokHarf: _enCokHarf,
                  ilkOdak: false,
                ),
              ],
              widget.degistirme
                  ? dlgCerceve('Bulma ve değiştirme tipleri', 4, 56, 136, 49)
                  : dlgCerceve('Bulma tipleri', 4, 29, 136, 37),
              _secenek(0, 'Tek kelime bul', secenekUstu, s.tekKelime, degis(tek: !s.tekKelime)),
              _secenek(1, 'Büyük ve küçük bul', secenekUstu + 12, s.buyukKucuk, degis(buyuk: !s.buyukKucuk)),
              if (widget.degistirme)
                _secenek(2, 'Bulduğun gibi değiştir', secenekUstu + 24, s.buldugunGibi, degis(gibi: !s.buldugunGibi)),
              // Rect3d (144, -20), 1 DLU en: düğmelerin solundaki çizgi.
              Positioned(
                left: dlu(144),
                top: 0,
                height: dlu(widget.degistirme ? 106 : 70),
                width: 2.0 * goruntuKatsayisi,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(left: win31Cizgi(renkKoyuKenar), right: win31Cizgi(renkAcikKenar)),
                  ),
                ),
              ),
              if (widget.degistirme) ...[
                dlgDugme(515, 148, 8, onBasildi: doluysa(widget.onBul)),
                dlgDugme(516, 148, 33, onBasildi: doluysa(widget.onDegistir)),
                dlgDugme(517, 148, 58, onBasildi: doluysa(widget.onHepsiniDegistir)),
                dlgDugme(2, 148, 83, onBasildi: widget.onKapat),
              ] else ...[
                dlgDugme(515, 148, 10, onBasildi: doluysa(widget.onBul)),
                dlgDugme(2, 148, 40, onBasildi: widget.onKapat),
              ],
            ],
          ),
        );
      },
    );
  }
}
