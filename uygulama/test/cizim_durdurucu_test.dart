import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonstar_retro/pencereler/cizim_durdurucu.dart';

void main() {
  test('"birak" sonrası motor kare istese de çizilmez', () async {
    final baglayici = CizimDurdurucu();
    var kare = 0;
    baglayici.addPersistentFrameCallback((_) => kare++);
    void kareIste() => baglayici
      ..handleBeginFrame(Duration.zero)
      ..handleDrawFrame();

    kareIste();
    expect(kare, 1);

    // Yerel kod motoru ancak bu yanıt gelince bırakır.
    final yanit = Completer<ByteData?>();
    baglayici.channelBuffers.push(
      cizimKanali.name,
      cizimKanali.codec.encodeMethodCall(const MethodCall('birak')),
      yanit.complete,
    );
    expect(await yanit.future, isNotNull);
    kareIste();
    expect(kare, 1);
  });
}
