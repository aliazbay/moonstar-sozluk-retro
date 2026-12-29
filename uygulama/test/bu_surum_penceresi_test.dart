import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonstar_retro/main.dart';
import 'package:moonstar_retro/pencereler/pencere_yonetimi.dart';

void main() {
  late List<MethodCall> cagrilar;

  Future<void> ac(WidgetTester tester, Pencere pencere) async {
    cagrilar = [];
    final haberci = tester.binding.defaultBinaryMessenger;
    haberci.setMockMethodCallHandler(pencereKanali, (cagri) async {
      cagrilar.add(cagri);
      return null;
    });
    addTearDown(() => haberci.setMockMethodCallHandler(pencereKanali, null));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = pencere.boyut * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MoonStarUygulamasi(pencere: pencere));
    await tester.pumpAndSettle();
  }

  testWidgets('menüden istenince ana pencere Bu Sürüm Hakkında penceresini açtırır', (tester) async {
    await ac(tester, Pencere.ana);
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      pencereKanali.name,
      pencereKanali.codec.encodeMethodCall(const MethodCall('menudenAc', 'bu-surum')),
      (_) {},
    );
    await tester.pump();
    final acilan = cagrilar.singleWhere((c) => c.method == 'ac');
    expect((acilan.arguments as Map)['baslik'], 'Bu Sürüm Hakkında');
  });

  testWidgets('Müjdat Özalp anılır, Esc kapatır', (tester) async {
    await ac(tester, Pencere.buSurum);
    expect(tester.takeException(), isNull);
    expect(find.text('Müjdat Özalp anısına'), findsOneWidget);
    expect(find.textContaining('Müjdat Özalp tarafından geliştirilen'), findsOneWidget);
    expect(find.text('Hazırlayandan bir not'), findsOneWidget);
    expect(
      tester.getRect(find.text('Sevgiler, Ali')).bottom,
      lessThan(tester.getRect(find.text('aliazbay10@gmail.com')).top),
    );
    expect(find.textContaining('Merhaba,\nBu programı'), findsOneWidget);
    expect(find.textContaining('kâr amacı gütmemektedir'), findsOneWidget);

    await tester.tap(find.text('github.com/aliazbay'));
    await tester.pump();
    expect(cagrilar.last.method, 'tarayicidaAc');
    expect(cagrilar.last.arguments, 'https://github.com/aliazbay');
    await tester.tap(find.text('aliazbay10@gmail.com'));
    await tester.pump();
    expect(cagrilar.last.arguments, 'mailto:aliazbay10@gmail.com');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(cagrilar.where((c) => c.method == 'kapat'), hasLength(1));
  });
}
