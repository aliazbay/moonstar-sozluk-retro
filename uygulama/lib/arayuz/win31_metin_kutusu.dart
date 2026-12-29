/// DLG kaynaklarındaki EDIT kontrolünün karşılığı. Orijinalde kendi kenarlığı
/// ve beyaz zemini yok: gri zeminde, çevresindeki Rect3d çerçevenin içinde
/// duruyor (referans/ingilizce-turkce.jpg).
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'win31.dart';

class Win31MetinKutusu extends StatelessWidget {
  const Win31MetinKutusu({
    super.key,
    required this.genislik,
    required this.yukseklik,
    required this.denetleyici,
    required this.degisti,
    this.enCokHarf,
    this.suzgecler = const [],
    this.ilkOdak = true,
    this.odak,
  });

  final double genislik;
  final double yukseklik;
  final TextEditingController denetleyici;
  final ValueChanged<String> degisti;
  final int? enCokHarf;
  final List<TextInputFormatter> suzgecler;
  final bool ilkOdak;
  final FocusNode? odak;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: genislik,
      height: yukseklik,
      child: Align(
        alignment: Alignment.topLeft,
        child: TextField(
          controller: denetleyici,
          onChanged: degisti,
          inputFormatters: [...suzgecler, if (enCokHarf != null) LengthLimitingTextInputFormatter(enCokHarf)],
          focusNode: odak,
          autofocus: ilkOdak,
          autocorrect: false,
          enableSuggestions: false,
          style: win31YaziStili,
          strutStyle: win31Satir,
          cursorColor: renkYazi,
          cursorWidth: goruntuKatsayisi.toDouble(),
          cursorRadius: Radius.zero,
          cursorOpacityAnimates: false,
          decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
        ),
      ),
    );
  }
}
