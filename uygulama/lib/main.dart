import 'package:material_ui/material_ui.dart';

import 'arayuz/tam_kat_olcek.dart';
import 'klavye/klavye.dart';
import 'klavye/klavye_uygula.dart';
import 'pencereler/cizim_durdurucu.dart';
import 'pencereler/pencere_yonetimi.dart';

void main(List<String> parametreler) {
  CizimDurdurucu();
  Klavye.ortak.yukle();
  runApp(MoonStarUygulamasi(pencere: Pencere.parametreden(parametreler)));
}

class MoonStarUygulamasi extends StatelessWidget {
  const MoonStarUygulamasi({super.key, this.pencere = Pencere.ana});

  final Pencere pencere;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: pencere.baslik,
      debugShowCheckedModeBanner: false,
      builder: (_, icerik) => TamKatOlcek(child: KlavyeUygula(child: icerik!)),
      home: pencere.govde(),
    );
  }
}
