import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moonstar_retro/arayuz/pencere_dugmesi.dart';
import 'package:moonstar_retro/arayuz/win31_liste.dart';
import 'package:moonstar_retro/main.dart';
import 'package:moonstar_retro/pencereler/pencere_yonetimi.dart';

void main() {
  late List<MethodCall> cagrilar;

  Win31Liste liste(WidgetTester tester, String ad) => tester.widget<Win31Liste>(find.byKey(Key(ad)));
  List<String> ogeler(WidgetTester tester, String ad) =>
      List.generate(liste(tester, ad).ogeSayisi, liste(tester, ad).ogeOlustur);
  String yazi(WidgetTester tester, String ad) => tester.widget<Text>(find.byKey(Key(ad))).data!;
  String kutu(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField)).controller!.text;

  Future<void> ac(WidgetTester tester, Pencere pencere) async {
    cagrilar = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pencereKanali, (c) async {
      cagrilar.add(c);
      return null;
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = pencere.boyut * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MoonStarUygulamasi(pencere: pencere));
    await tester.pumpAndSettle();
  }

  Future<void> yaz(WidgetTester tester, String metin) async {
    await tester.enterText(find.byType(TextField), metin);
    await tester.pumpAndSettle();
  }

  testWidgets('Türkçe / İngilizce: ekli sözcük kökün terimlerini getirir', (tester) async {
    await ac(tester, Pencere.turkceIngilizce);
    expect(ogeler(tester, 'solListe'), isEmpty);
    await yaz(tester, 'geliyorum');
    expect(liste(tester, 'solListe').seciliIndeks, 3);
    expect(yazi(tester, 'seciliKarsilik'), 'to grow up');

    await tester.tap(find.text('gelecek hafta'));
    await tester.pumpAndSettle();
    expect(ogeler(tester, 'sagListe'), ['next week']);
    expect(yazi(tester, 'seciliKarsilik'), 'next week');
    expect(kutu(tester), 'geliyorum', reason: 'listeden seçmek kutudaki yazıyı değiştirmez');

    await yaz(tester, 'geliyorumm');
    expect(ogeler(tester, 'solListe'), isEmpty);
    expect(yazi(tester, 'seciliKarsilik'), '');
  });

  testWidgets('Türkçe / İngilizce: Tamam ve Esc kapatır', (tester) async {
    await ac(tester, Pencere.turkceIngilizce);
    await tester.tap(find.byKey(const Key('dugme501')));
    await tester.pumpAndSettle();
    expect(cagrilar.where((c) => c.method == 'kapat'), hasLength(1));
    await tester.tap(find.byType(TextField));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(cagrilar.where((c) => c.method == 'kapat'), hasLength(2));
  });

  testWidgets('Eş Anlamlılar: gruplar, kök ve grup değiştirme', (tester) async {
    await ac(tester, Pencere.esAnlamlilar);
    await yaz(tester, 'gözlerin');
    expect(yazi(tester, 'kokSozcuk'), 'göz');
    expect(liste(tester, 'gruplar').seciliIndeks, 0);
    expect(ogeler(tester, 'esAnlamlilar').first, 'bakış');

    await tester.tap(find.text('2.Anlam'));
    await tester.pumpAndSettle();
    expect(ogeler(tester, 'esAnlamlilar').first, 'boşluk');
    expect(liste(tester, 'esAnlamlilar').seciliIndeks, 0);

    await yaz(tester, 'gözlx');
    expect(yazi(tester, 'kokSozcuk'), '');
    expect(ogeler(tester, 'gruplar'), isEmpty);
  });

  testWidgets('Eş Anlamlılar: çift tıklanan sözcük aranır, çok sözcüklünün ilki alınır', (tester) async {
    await ac(tester, Pencere.esAnlamlilar);
    await yaz(tester, 'göz');
    Future<void> ciftTikla(String s) async {
      await tester.tap(find.text(s));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.text(s));
      await tester.pumpAndSettle();
    }

    await ciftTikla('görme');
    expect(kutu(tester), 'görme');
    await yaz(tester, 'göz');
    await ciftTikla('bakış açısı');
    expect(kutu(tester), 'bakış');
  });

  testWidgets('Eş Anlamlılar: ana pencereden açılınca Değiştir soluk, kutu 30 harf', (tester) async {
    await ac(tester, Pencere.esAnlamlilar);
    expect(tester.widget<PencereDugmesi>(find.byKey(const Key('dugme516'))).etkin, isFalse);
    await yaz(tester, 'a' * 40);
    expect(kutu(tester), 'a' * 30);
  });

  testWidgets('Ana penceredeki iki düğme pencerelerini açar', (tester) async {
    await ac(tester, Pencere.ana);
    for (final no in [201, 202]) {
      await tester.tap(find.byKey(Key('dugme$no')));
      await tester.pump();
    }
    expect(
      [for (final c in cagrilar.where((c) => c.method == 'ac')) (c.arguments as Map)['ad']],
      [
        'turkce-ingilizce', 'es-anlamlilar', //
      ],
    );
  });
}
