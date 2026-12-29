import 'package:flutter/services.dart' show rootBundle;

import 'dil_motoru.dart';

class DilDeposu {
  static DilMotoru? _onbellek;

  static Future<DilMotoru> yukle() async {
    final onbellek = _onbellek;
    if (onbellek != null) return onbellek;
    final [tur, tes, ing, soz] = [
      for (final ad in const ['TUR', 'TES', 'ING', 'SOZ'])
        await rootBundle
            .load('assets/veri/MTU.$ad')
            .then((v) => v.buffer.asUint8List(v.offsetInBytes, v.lengthInBytes)),
    ];
    return _onbellek = DilMotoru(tur: tur, tes: tes, ing: ing, soz: soz);
  }
}
