/// Kapanan pencerenin çizimini durdurur.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const cizimKanali = MethodChannel('moonstar/cizim');

/// Flutter'ın macOS motoru, çizilmiş ama ekrana konmamış kare varken yok
/// edilirse program çöker. Yerel kod pencere kapanınca "birak" der; yanıttan
/// sonra bu motor bir daha kare çizmez ve güvenle yok edilebilir.
class CizimDurdurucu extends WidgetsFlutterBinding {
  CizimDurdurucu() {
    cizimKanali.setMethodCallHandler((cagri) async {
      if (cagri.method == 'birak') _birakti = true;
    });
  }

  bool _birakti = false;

  // Kareyi istememek yetmiyor: motor, başka pencereler açılıp kapandıkça
  // kapalı pencereye de kendiliğinden kare çizdiriyor.

  @override
  void handleBeginFrame(Duration? rawTimeStamp) {
    if (!_birakti) super.handleBeginFrame(rawTimeStamp);
  }

  @override
  void handleDrawFrame() {
    if (!_birakti) super.handleDrawFrame();
  }
}
