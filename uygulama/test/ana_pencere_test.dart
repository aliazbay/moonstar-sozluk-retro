import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moonstar_retro/arayuz/pencere_dugmesi.dart';
import 'package:moonstar_retro/arayuz/uc_boyutlu_cerceve.dart';
import 'package:moonstar_retro/denetim/veri_klasoru.dart';
import 'package:moonstar_retro/main.dart';
import 'package:moonstar_retro/pencereler/ana_pencere.dart';
import 'package:moonstar_retro/pencereler/ingilizce_turkce_penceresi.dart';
import 'package:moonstar_retro/pencereler/pencere_yonetimi.dart';

Finder _dugme(int no) => find.byKey(Key('dugme$no'));

String _resim(WidgetTester tester, Finder dugme) {
  final resim = tester.widget<Image>(find.descendant(of: dugme, matching: find.byType(Image))).image;
  return ((resim is ExactAssetImage) ? resim.assetName : (resim as AssetImage).assetName).split('/').last;
}

Future<void> _ac(WidgetTester tester, {Pencere pencere = Pencere.ana, Size boyut = const Size(700, 494)}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = boyut;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MoonStarUygulamasi(pencere: pencere));
  await tester.pumpAndSettle();
}

/// Yerel pencere kodunun yerine geçer; [cevap] null ise platformda karşılığı
/// yokmuş gibi davranır.
List<MethodCall> _kanaliTaklitEt(WidgetTester tester, {required bool yerelVar}) {
  final cagrilar = <MethodCall>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pencereKanali, (cagri) async {
    cagrilar.add(cagri);
    if (!yerelVar) throw MissingPluginException();
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pencereKanali, null));
  return cagrilar;
}

void main() {
  // Bu Sürüm düğmesine önceden basılmış: pencere orijinal hâlinde.
  setUp(() async {
    anaPencereKlasoru = VeriKlasoru(null);
    await anaPencereKlasoru.yaz('bu-surum-goruldu', '');
  });

  testWidgets('Bu Sürüm düğmesi ilk açılışta üstte, bir kez basılıp kapatılınca kalkar', (tester) async {
    anaPencereKlasoru = VeriKlasoru(null);
    final kapanis = Completer<void>();
    final cagrilar = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pencereKanali, (cagri) async {
      cagrilar.add(cagri);
      if (cagri.method == 'ac') await kapanis.future;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pencereKanali, null));
    final buSurum = find.byKey(const Key('buSurum'));

    await _ac(tester, boyut: const Size(700, 558));
    expect(cagrilar.single.method, 'boyut');
    expect(cagrilar.single.arguments, {'en': 700.0, 'boy': 558.0});
    final dugme = tester.getRect(buSurum), cerceve = tester.getRect(find.byType(CokukCerceve).first);
    expect(dugme, const Rect.fromLTWH(20, 20, 660, 44));
    expect(cerceve.topLeft, const Offset(20, 84));
    expect(_resim(tester, _dugme(200)), '5200.png', reason: 'ilk odak yine Türkçe Denetim');

    // Açtığı pencere kapanana kadar durur; ikinci tıklama yeniden açmaz.
    await tester.tap(buSurum);
    await tester.pumpAndSettle();
    await tester.tap(buSurum);
    await tester.pumpAndSettle();
    final acilan = cagrilar.singleWhere((c) => c.method == 'ac').arguments as Map;
    expect((acilan['ad'], acilan['bekle']), ('bu-surum', true));
    expect(buSurum, findsOneWidget);

    kapanis.complete();
    await tester.pumpAndSettle();
    expect(buSurum, findsNothing);
    expect(cagrilar.last.arguments, {'en': 700.0, 'boy': 494.0});
    expect(_resim(tester, _dugme(200)), '5200.png', reason: 'odak düğmeyle birlikte kaybolmaz');

    // Sonraki açılışta görünmez, pencere orijinal ölçüsünde kalır.
    cagrilar.clear();
    await tester.pumpWidget(const SizedBox());
    await _ac(tester);
    expect(buSurum, findsNothing);
    expect(cagrilar, isEmpty);
  });

  test('pencere main parametresinden seçilir, tanınmayan parametre ana pencereyi açar', () {
    expect(Pencere.parametreden([]), Pencere.ana);
    expect(Pencere.parametreden(['-NSDocumentRevisionsDebugMode', 'YES']), Pencere.ana);
    expect(Pencere.parametreden(['ingilizce-turkce']), Pencere.ingilizceTurkce);
  });

  testWidgets('altı düğme referans/ana-pencere.jpg ile aynı yerde', (tester) async {
    await _ac(tester);
    const yerler = {
      200: Offset(15, 15),
      201: Offset(123, 15),
      202: Offset(231, 15),
      203: Offset(15, 69),
      204: Offset(123, 69),
      205: Offset(231, 69),
    };
    expect(find.byType(PencereDugmesi), findsNWidgets(6));
    for (final MapEntry(key: no, value: yer) in yerler.entries) {
      expect(tester.getRect(_dugme(no)), (yer * 2) & const Size(208, 100), reason: '$no');
    }
  });

  testWidgets('açılışta odak Türkçe Denetim düğmesinde, tıklanan düğme odağı alır', (tester) async {
    _kanaliTaklitEt(tester, yerelVar: true);
    await _ac(tester);
    expect(_resim(tester, _dugme(200)), '5200.png');
    expect(_resim(tester, _dugme(203)), '1203.png');

    final parmak = await tester.startGesture(tester.getCenter(_dugme(203)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_resim(tester, _dugme(203)), '3203.png');
    await parmak.up();
    await tester.pumpAndSettle();
    expect(_resim(tester, _dugme(203)), '5203.png');
    expect(_resim(tester, _dugme(200)), '1200.png');
  });

  testWidgets('İngilizce / Türkçe düğmesi sözlük penceresini açtırır', (tester) async {
    final cagrilar = _kanaliTaklitEt(tester, yerelVar: true);
    await _ac(tester);
    await tester.tap(_dugme(204));
    await tester.pumpAndSettle();

    expect(cagrilar.single.method, 'ac');
    expect(cagrilar.single.arguments, {
      'ad': 'ingilizce-turkce',
      'baslik': 'İngilizce Türkçe Sözlük',
      'en': 796.0,
      'boy': 692.0,
    });
    expect(find.byType(AnaPencere), findsOneWidget);
  });

  testWidgets('odaklı düğme Enter ile basılır', (tester) async {
    final cagrilar = _kanaliTaklitEt(tester, yerelVar: true);
    await _ac(tester);
    await tester.tap(_dugme(204));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(cagrilar.map((c) => c.method), ['ac', 'ac']);
  });

  testWidgets('sözlükteki Tamam pencereyi kapattırır', (tester) async {
    final cagrilar = _kanaliTaklitEt(tester, yerelVar: true);
    await _ac(tester, pencere: Pencere.ingilizceTurkce, boyut: const Size(796, 692));
    await tester.tap(find.byType(PencereDugmesi));
    await tester.pumpAndSettle();
    expect(cagrilar.single.method, 'kapat');
  });

  testWidgets('yerel pencere kodu yoksa sözlük aynı pencerede açılır, Tamam geri döner', (tester) async {
    _kanaliTaklitEt(tester, yerelVar: false);
    await _ac(tester, boyut: const Size(796, 692));
    await tester.tap(_dugme(204));
    await tester.pumpAndSettle();
    expect(find.byType(IngilizceTurkcePenceresi), findsOneWidget);

    await tester.tap(find.byType(PencereDugmesi).last);
    await tester.pumpAndSettle();
    expect(find.byType(IngilizceTurkcePenceresi), findsNothing);
    expect(find.byType(AnaPencere), findsOneWidget);
  });
}
