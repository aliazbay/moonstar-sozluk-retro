import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonstar_retro/arayuz/tam_kat_olcek.dart';
import 'package:moonstar_retro/arayuz/win31.dart';
import 'package:moonstar_retro/main.dart';
import 'package:moonstar_retro/pencereler/ana_pencere.dart';
import 'package:moonstar_retro/pencereler/pencere_yonetimi.dart';

void main() {
  test("Windows'un ara ölçekleri yarımın katına iner, macOS'unkiler aynı kalır", () {
    for (final (ekran, olcek) in const [
      (0.9, 1.0),
      (1.0, 1.0),
      (1.25, 1.0),
      (1.5, 1.5),
      (1.75, 1.5),
      (2.0, 2.0),
      (2.25, 2.0),
      (2.5, 2.5),
      (3.0, 3.0),
    ]) {
      expect(tamKatOlcek(ekran), olcek, reason: '$ekran');
      expect(olcek * goruntuKatsayisi % 1, 0);
    }
  });

  for (final (ekran, kat) in [(1.0, 2), (1.25, 2), (1.5, 3), (1.75, 3), (2.0, 4)]) {
    testWidgets('%${(ekran * 100).round()} ölçekte resimler tam $kat kat çizilir, düğme yerinde basılır', (
      tester,
    ) async {
      final acilan = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pencereKanali, (cagri) async {
        if (cagri.method == 'ac') acilan.add((cagri.arguments as Map)['ad']);
        return null;
      });
      await anaPencereKlasoru.yaz('bu-surum-goruldu', '');
      // Yerel kodun açtığı boy.
      tester.view.devicePixelRatio = ekran;
      tester.view.physicalSize = anaPencereBoyutu * kat.toDouble();
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MoonStarUygulamasi());
      await tester.pumpAndSettle();
      for (final resim in find.byType(RawImage).evaluate()) {
        final kutu = resim.renderObject! as RenderBox;
        final cizilen = MatrixUtils.transformRect(kutu.getTransformTo(null), Offset.zero & kutu.size);
        final goruntu = (resim.widget as RawImage).image;
        if (goruntu == null) continue;
        expect(cizilen.width * ekran / goruntu.width, moreOrLessEquals(kat.toDouble()));
        expect(cizilen.height * ekran / goruntu.height, moreOrLessEquals(kat.toDouble()));
        expect((cizilen.left * ekran) % 1, moreOrLessEquals(0, epsilon: 1e-6));
      }
      // Adam Asma düğmesinin orijinal yeri.
      await tester.tapAt(const Offset(231 + 52, 69 + 25) * (kat / ekran));
      await tester.pumpAndSettle();
      expect(acilan, ['adam-asma']);
    });
  }
}
