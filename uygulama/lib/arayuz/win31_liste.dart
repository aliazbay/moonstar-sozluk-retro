/// DLG kaynaklarındaki LIST kontrolünün karşılığı: beyaz zeminli, siyah
/// kenarlı liste kutusu. Windows liste kutusu yarım satır göstermez, yüksekliği
/// tam satıra yuvarlanır (92 DLU = 184 piksel -> 11 satır + 2 kenar = 178,
/// referans görüntüde de böyle). Çubuk yalnızca liste taşınca görünür.
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'win31.dart';
import 'win31_kaydirma_cubugu.dart';

/// Seçili satır görünmüyorsa liste ona kadar kayar.
void listedeGoster(ScrollController kontrolcu, int indeks) {
  if (!kontrolcu.hasClients) return;
  final yer = kontrolcu.position;
  final ust = indeks * Win31Liste.satirYuksekligi, alt = ust + Win31Liste.satirYuksekligi;
  final hedef = ust < yer.pixels
      ? ust
      : alt > yer.pixels + yer.viewportDimension
      ? alt - yer.viewportDimension
      : yer.pixels;
  kontrolcu.jumpTo(hedef.clamp(0, yer.maxScrollExtent));
}

class Win31Liste extends StatelessWidget {
  const Win31Liste({
    super.key,
    required this.genislik,
    required this.yukseklik,
    required this.ogeSayisi,
    required this.ogeOlustur,
    required this.seciliIndeks,
    required this.onSecildi,
    this.onCiftTiklandi,
    required this.kaydirmaKontrolcusu,
  });

  final double genislik;
  final double yukseklik;
  final int ogeSayisi;
  final String Function(int indeks) ogeOlustur;
  final int? seciliIndeks;
  final void Function(int indeks) onSecildi;
  final void Function(int indeks)? onCiftTiklandi;
  final ScrollController kaydirmaKontrolcusu;

  static final double satirYuksekligi = dlu(satirYuksekligiDlu);

  @override
  Widget build(BuildContext context) {
    final kenar = goruntuKatsayisi.toDouble();
    final gorunurSatir = (yukseklik - 2 * kenar) ~/ satirYuksekligi;
    final icYukseklik = gorunurSatir * satirYuksekligi;

    return Align(
      alignment: Alignment.topLeft,
      child: Container(
        width: genislik,
        height: icYukseklik + 2 * kenar,
        decoration: BoxDecoration(color: renkListeZemin, border: Border.fromBorderSide(win31Cizgi(renkKaraKenar))),
        child: Row(
          children: [
            Expanded(
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                child: ListView.builder(
                  controller: kaydirmaKontrolcusu,
                  physics: const ClampingScrollPhysics(),
                  itemExtent: satirYuksekligi,
                  itemCount: ogeSayisi,
                  itemBuilder: _satir,
                ),
              ),
            ),
            if (ogeSayisi > gorunurSatir)
              Win31KaydirmaCubugu(
                kontrolcu: kaydirmaKontrolcusu,
                icerikYuksekligi: ogeSayisi * satirYuksekligi,
                gorunurYukseklik: icYukseklik,
                satirYuksekligi: satirYuksekligi,
              ),
          ],
        ),
      ),
    );
  }

  Widget _satir(BuildContext context, int indeks) {
    final secili = indeks == seciliIndeks;
    return GestureDetector(
      onDoubleTap: onCiftTiklandi == null ? null : () => onCiftTiklandi!(indeks),
      // Windows'taki gibi basar basmaz seçilir, çift tıklama beklenmez.
      child: Listener(
        onPointerDown: (olay) {
          if (olay.buttons == kPrimaryButton) onSecildi(indeks);
        },
        child: Container(
          color: secili ? renkSecili : renkListeZemin,
          padding: EdgeInsets.only(left: dlu(1)),
          child: Text(
            ogeOlustur(indeks),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.clip,
            strutStyle: win31Satir,
            style: win31YaziStili.copyWith(color: secili ? renkSeciliYazi : renkYazi),
          ),
        ),
      ),
    );
  }
}
