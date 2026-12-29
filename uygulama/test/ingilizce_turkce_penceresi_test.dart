import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moonstar_retro/arayuz/win31_kaydirma_cubugu.dart';
import 'package:moonstar_retro/arayuz/win31_liste.dart';
import 'package:moonstar_retro/main.dart';
import 'package:moonstar_retro/pencereler/pencere_yonetimi.dart';

final _sol = find.byKey(const Key('solListe'));
final _sag = find.byKey(const Key('sagListe'));

Win31Liste _liste(WidgetTester tester, Finder bul) => tester.widget<Win31Liste>(bul);

List<String> _ogeler(WidgetTester tester, Finder bul) {
  final liste = _liste(tester, bul);
  return List.generate(liste.ogeSayisi, liste.ogeOlustur);
}

String _altKutu(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('seciliKarsilik'))).data!;

Future<void> _ac(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(796, 692);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MoonStarUygulamasi(pencere: Pencere.ingilizceTurkce));
  await tester.pumpAndSettle();
}

Future<void> _yaz(WidgetTester tester, String metin) async {
  await tester.enterText(find.byType(TextField), metin);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('apple yazınca ilk eşleşen ve karşılığı seçili gelir', (tester) async {
    await _ac(tester);
    await _yaz(tester, 'apple');

    expect(_ogeler(tester, _sol).first, 'apple');
    expect(_liste(tester, _sol).seciliIndeks, 0);
    expect(_ogeler(tester, _sag), ['elma']);
    expect(_liste(tester, _sag).seciliIndeks, 0);
    expect(_altKutu(tester), 'elma');
  });

  testWidgets('live yazınca liste süzülür, alttaki kutuda numara görünmez', (tester) async {
    await _ac(tester);
    await _yaz(tester, 'live');

    expect(_ogeler(tester, _sol), hasLength(8));
    expect(_ogeler(tester, _sol).every((s) => s.startsWith('live')), isTrue);
    expect(_altKutu(tester), 'yaşamak');
    // Sol liste sığıyor, sağdaki taşıyor: referanstaki gibi tek çubuk var.
    expect(find.descendant(of: _sol, matching: find.byType(Win31KaydirmaCubugu)), findsNothing);
    expect(find.descendant(of: _sag, matching: find.byType(Win31KaydirmaCubugu)), findsOneWidget);

    await tester.tap(find.text(' 3.gereksinimlerini karşılamak'));
    await tester.pumpAndSettle();
    expect(_altKutu(tester), 'gereksinimlerini karşılamak');

    await tester.tap(find.text('   geçinmek'));
    await tester.pumpAndSettle();
    expect(_altKutu(tester), 'geçinmek');
  });

  testWidgets('soldan sözcük seçince karşılıkları gelir', (tester) async {
    await _ac(tester);
    await _yaz(tester, 'live');
    await tester.tap(find.text('livelihood'));
    await tester.pumpAndSettle();

    expect(_ogeler(tester, _sag), ['geçim', 'geçinme']);
    expect(_altKutu(tester), 'geçim');
  });

  testWidgets('kaydırılmış liste yeni aramada başa döner', (tester) async {
    await _ac(tester);
    final denetleyici = _liste(tester, _sol).kaydirmaKontrolcusu;
    denetleyici.jumpTo(5000);
    await tester.pumpAndSettle();
    await _yaz(tester, 'a');
    expect(denetleyici.offset, 0);
  });

  testWidgets('tanımı boş auction: karşılık ve alt kutu boş kalır', (tester) async {
    await _ac(tester);
    await _yaz(tester, 'auction');
    final sira = _ogeler(tester, _sol).lastIndexOf('auction');
    await tester.tap(find.text('auction').last);
    await tester.pumpAndSettle();

    expect(_liste(tester, _sol).seciliIndeks, sira);
    expect(_ogeler(tester, _sag), isEmpty);
    expect(_altKutu(tester), '');
  });

  testWidgets('eşleşme yoksa iki liste de boşalır', (tester) async {
    await _ac(tester);
    await _yaz(tester, 'xyzq');
    expect(_ogeler(tester, _sol), isEmpty);
    expect(_ogeler(tester, _sag), isEmpty);
    expect(_altKutu(tester), '');
  });
}
