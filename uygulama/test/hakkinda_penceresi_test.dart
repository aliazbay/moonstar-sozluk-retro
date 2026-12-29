import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moonstar_retro/denetim/veri_klasoru.dart';
import 'package:moonstar_retro/main.dart';
import 'package:moonstar_retro/pencereler/ana_pencere.dart';
import 'package:moonstar_retro/pencereler/hakkinda_penceresi.dart';
import 'package:moonstar_retro/pencereler/pencere_yonetimi.dart';

void main() {
  late List<MethodCall> cagrilar;

  Future<void> ac(WidgetTester tester, Pencere pencere) async {
    cagrilar = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pencereKanali, (cagri) async {
      cagrilar.add(cagri);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pencereKanali, null));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = pencere.boyut * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MoonStarUygulamasi(pencere: pencere));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
  }

  List<Object?> acilanlar() => [
    for (final c in cagrilar)
      if (c.method == 'ac') (c.arguments as Map)['ad'],
  ];

  testWidgets('ana pencerede düğme dışında her yer Hakkında penceresini açar', (tester) async {
    // Üstte "Bu Sürüm Hakkında" düğmesi yokken, orijinal ölçüde.
    anaPencereKlasoru = VeriKlasoru(null);
    await anaPencereKlasoru.yaz('bu-surum-goruldu', '');
    await ac(tester, Pencere.ana);
    // Orijinal piksel: logo, bilgisayar, aralarındaki boşluk, kenarlar.
    const yerler = [Offset(230, 180), Offset(60, 180), Offset(114, 180), Offset(5, 12), Offset(183, 244)];
    for (final yer in yerler) {
      cagrilar.clear();
      await tester.tapAt(yer * 2);
      await tester.pump();
      expect(acilanlar(), ['hakkinda'], reason: '$yer');
    }

    cagrilar.clear();
    await tester.tap(find.byKey(const Key('dugme205')));
    await tester.tap(find.byKey(const Key('dugme203')));
    await tester.pump();
    expect(acilanlar(), ['adam-asma', 'klavye']);
  });

  testWidgets('yazılar, yerler ve açılış sesi orijinaldeki gibi', (tester) async {
    await ac(tester, Pencere.hakkinda);
    expect(tester.takeException(), isNull);
    expect(find.text('MoonStar Türkçe Dil Kılavuzu'), findsOneWidget);
    expect(find.text('D İ K K A T'), findsOneWidget);
    expect(find.textContaining("sadece İHLAS A.Ş.'nin pazarladığı bilgisayarlar"), findsOneWidget);
    expect(tester.getTopLeft(find.text('MoonStar Türkçe Dil Kılavuzu')), const Offset(88, 13) * 2);
    expect(tester.getRect(find.byKey(const Key('dugme501'))), const Rect.fromLTWH(125 * 2, 290 * 2, 63 * 2, 39 * 2));

    final tamam = tester.widget<Image>(
      find.descendant(of: find.byKey(const Key('dugme501')), matching: find.byType(Image)),
    );
    expect('${tamam.image}', contains('5501.png'), reason: 'odak açılışta Tamam düğmesinde');

    final sesler = [
      for (final c in cagrilar)
        if (c.method == 'ses') (c.arguments as Uint8List).length,
    ];
    final mt2 = await tester.runAsync(() => rootBundle.load('assets/ses/MT2.WAV'));
    expect(sesler, [mt2!.lengthInBytes]);
  });

  for (final tus in [LogicalKeyboardKey.enter, LogicalKeyboardKey.escape]) {
    testWidgets('${tus.keyLabel} pencereyi kapatır', (tester) async {
      await ac(tester, Pencere.hakkinda);
      await tester.sendKeyEvent(tus);
      await tester.pump();
      expect(cagrilar.where((c) => c.method == 'kapat'), hasLength(1));
    });
  }

  testWidgets('Bu Sürüm düğmesi anma penceresini açar, Hakkında açık kalır', (tester) async {
    await ac(tester, Pencere.hakkinda);
    await tester.tap(find.byKey(const Key('buSurum')));
    await tester.pump();
    expect(acilanlar(), ['bu-surum']);
    expect(cagrilar.where((c) => c.method == 'kapat'), isEmpty);
  });

  testWidgets('Tab ile Bu Sürüm düğmesine geçilir, Enter onu açar', (tester) async {
    await ac(tester, Pencere.hakkinda);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(acilanlar(), ['bu-surum']);
    expect(cagrilar.where((c) => c.method == 'kapat'), isEmpty);
  });

  testWidgets('Tamam pencereyi kapatır', (tester) async {
    await ac(tester, Pencere.hakkinda);
    expect(find.byType(HakkindaPenceresi), findsOneWidget);
    await tester.tap(find.byKey(const Key('dugme501')));
    await tester.pump();
    expect(cagrilar.where((c) => c.method == 'kapat'), hasLength(1));
  });
}
