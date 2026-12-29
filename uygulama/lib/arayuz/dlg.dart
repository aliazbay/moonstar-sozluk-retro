/// cikti/arayuz.txt'deki DLG kontrollerini kaynaktaki koordinatlarıyla (DLU)
/// yerleştiren yardımcılar. Bir pencerenin [Stack]'inde kullanılırlar.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'pencere_dugmesi.dart';
import 'uc_boyutlu_cerceve.dart';
import 'win31.dart';
import 'win31_metin_kutusu.dart';

Widget dlgKonum(num x, num y, num en, num boy, Widget child) =>
    Positioned(left: dlu(x), top: dlu(y), width: dlu(en), height: dlu(boy), child: child);

/// Rect3d. Kaynaktaki 65531 gibi değerler eksi: -5.
Widget dlgCerceve(String baslik, num x, num y, num en, num boy) =>
    dlgKonum(x, y, en, boy, UcBoyutluCerceve(baslik: baslik, genislik: dlu(en), yukseklik: dlu(boy)));

/// PushBtn, 32x20. [onBasildi] null ise soluk (soluk_501.png gibi).
Widget dlgDugme(int no, num x, num y, {VoidCallback? onBasildi, FocusNode? odak, bool ilkOdak = false}) => dlgKonum(
  x,
  y,
  32,
  20,
  // Düğme resmi kontrolün bir piksel içinde durur.
  Padding(
    padding: const EdgeInsets.only(left: 1.0 * goruntuKatsayisi, top: 1.0 * goruntuKatsayisi),
    child: PencereDugmesi(
      key: Key('dugme$no'),
      kaynakNo: no,
      olcek: goruntuKatsayisi,
      etkin: onBasildi != null,
      solukResim: 'soluk_$no',
      odak: odak,
      ilkOdak: ilkOdak,
      onBasildi: onBasildi ?? () {},
    ),
  ),
);

/// TXT, tek satır.
Widget dlgYazi(String metin, num x, num y, num en, num boy, {Key? key, TextAlign? hiza}) => dlgKonum(
  x,
  y,
  en,
  boy,
  Text(
    metin,
    key: key,
    style: win31YaziStili,
    strutStyle: win31Satir,
    textAlign: hiza,
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.clip,
  ),
);

/// EDIT: siyah kenarlı kutu. Rect3d içindeki kenarsız kutular için
/// [Win31MetinKutusu] doğrudan kullanılır.
Widget dlgMetinKutusu(
  num x,
  num y,
  num en,
  num boy, {
  Key? key,
  required TextEditingController denetleyici,
  required ValueChanged<String> degisti,
  int? enCokHarf,
  List<TextInputFormatter> suzgecler = const [],
  Color zemin = renkListeZemin,
  bool ilkOdak = true,
  FocusNode? odak,
}) => dlgKonum(
  x,
  y,
  en,
  boy,
  Container(
    decoration: BoxDecoration(color: zemin, border: Border.fromBorderSide(win31Cizgi(renkKaraKenar))),
    padding: const EdgeInsets.fromLTRB(2.0 * goruntuKatsayisi, 3.0 * goruntuKatsayisi, 2.0 * goruntuKatsayisi, 0),
    child: Win31MetinKutusu(
      key: key,
      genislik: dlu(en),
      yukseklik: dlu(boy),
      denetleyici: denetleyici,
      degisti: degisti,
      enCokHarf: enCokHarf,
      suzgecler: suzgecler,
      ilkOdak: ilkOdak,
      odak: odak,
    ),
  ),
);

/// StBm
Widget dlgResim(int no, num x, num y) => Positioned(
  left: dlu(x),
  top: dlu(y),
  child: Image.asset('assets/bitmap/$no.png', scale: 1 / goruntuKatsayisi, filterQuality: FilterQuality.none),
);

/// Pencerenin varsayılan düğmesi: odaktaki kontrolün kendi işlemediği Enter.
class EnterIsler extends StatelessWidget {
  const EnterIsler({super.key, required this.onEnter, required this.child});

  final VoidCallback onEnter;
  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: (_, olay) {
      if (olay is! KeyDownEvent ||
          olay.logicalKey != LogicalKeyboardKey.enter && olay.logicalKey != LogicalKeyboardKey.numpadEnter) {
        return KeyEventResult.ignored;
      }
      onEnter();
      return KeyEventResult.handled;
    },
    child: child,
  );
}
