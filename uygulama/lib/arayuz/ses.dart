/// Orijinal programın sesleri (MT1.WAV ...). Orijinaldeki gibi arka planda
/// çalar ve yeni ses öncekini keser.
library;

import 'package:flutter/services.dart';

import '../pencereler/pencere_yonetimi.dart';

Future<void> sesCal(int no) async {
  final veri = await rootBundle.load('assets/ses/MT$no.WAV');
  try {
    await pencereKanali.invokeMethod<void>('ses', veri.buffer.asUint8List(veri.offsetInBytes, veri.lengthInBytes));
  } on MissingPluginException {
    // Bu platformda ses çalan yerel kod henüz yok.
  }
}
