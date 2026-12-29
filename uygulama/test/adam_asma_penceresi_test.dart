import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moonstar_retro/arayuz/win31.dart';
import 'package:moonstar_retro/oyun/oyun_sozcukleri.dart';
import 'package:moonstar_retro/pencereler/adam_asma_penceresi.dart';
import 'package:moonstar_retro/pencereler/pencere_yonetimi.dart';

final _basla = find.byKey(const Key('dugme505'));
final _sozluk = find.byKey(const Key('dugme511'));
final _iptal = find.byKey(const Key('dugme2'));
Finder _harf(String harf) => find.byKey(Key('harf$harf'));

String _resim(WidgetTester tester, Finder icinde) {
  final resim = tester.widget<Image>(find.descendant(of: icinde, matching: find.byType(Image), matchRoot: true).first);
  final saglayici = resim.image;
  return (saglayici is ExactAssetImage ? saglayici.assetName : (saglayici as AssetImage).assetName).split('/').last;
}

String _yazi(WidgetTester tester, String anahtar) => tester.widget<Text>(find.byKey(Key(anahtar))).data!;

void main() {
  late List<MethodCall> cagrilar;
  late List<OyunKaynagi> kaynaklar;
  List<int> sesBoylari() => [
    for (final c in cagrilar)
      if (c.method == 'ses') (c.arguments as Uint8List).length,
  ];

  Future<void> ac(WidgetTester tester, {String sozcuk = 'TEKİN'}) async {
    cagrilar = [];
    kaynaklar = [];
    final saklananlar = <String, int>{};
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pencereKanali, (cagri) async {
      cagrilar.add(cagri);
      if (cagri.method == 'sakla') {
        final p = cagri.arguments as Map;
        saklananlar[p['anahtar'] as String] = p['deger'] as int;
      }
      return cagri.method == 'oku' ? saklananlar[cagri.arguments] : null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pencereKanali, null));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = adamAsmaBoyutu * goruntuKatsayisi.toDouble();
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: PencereZemini(
          child: AdamAsmaPenceresi(
            sozcukSec: (kaynak) async {
              kaynaklar.add(kaynak);
              return sozcuk;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> bas(WidgetTester tester, Finder dugme) async {
    await tester.tap(dugme);
    // Ses dosyası gerçek zamanda okunuyor.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
  }

  testWidgets('açılışta harfler soluk, odak Başla düğmesinde', (tester) async {
    await ac(tester);
    expect(_resim(tester, _harf('A')), 'soluk_harf.png');
    expect(_resim(tester, _harf('?')), 'soluk_harf.png');
    expect(_resim(tester, _basla), '5505.png');
    expect(_resim(tester, _sozluk), '1511.png');
    expect(_resim(tester, _iptal), '1002.png');
    expect(_yazi(tester, 'puan'), '10000');
    expect(_yazi(tester, 'sozcuk'), '');
    expect(_resim(tester, find.byKey(const Key('daragaci'))), '7600.png');
  });

  testWidgets('düğmeler DLG 2203 yerlerinde, resim bir piksel içeride', (tester) async {
    await ac(tester);
    for (final (dugme, x, y, en, boy) in [
      (_harf('A'), 23, 23, 25, 25),
      (_harf('L'), 23, 387, 25, 25),
      (_harf('M'), 49, 23, 25, 25),
      (_harf('?'), 49, 387, 25, 25),
      (_sozluk, 111, 375, 63, 39),
      (_basla, 191, 375, 63, 39),
      (_iptal, 271, 375, 63, 39),
    ]) {
      expect(tester.getRect(dugme), Rect.fromLTWH(x * 2, y * 2, en * 2, boy * 2), reason: '$dugme');
    }
  });

  testWidgets('oyun başlar, kazanılır ve yeniden başlatılabilir', (tester) async {
    await ac(tester);
    await bas(tester, _basla);
    expect(_yazi(tester, 'sozcuk'), '_ _ _ _ _');
    expect(_resim(tester, _basla), 'soluk_505.png');
    expect(_resim(tester, _sozluk), 'soluk_511.png');
    expect(_resim(tester, _iptal), '5002.png');
    expect(_resim(tester, _harf('A')), '1800.png');

    await bas(tester, _harf('A'));
    expect(_resim(tester, _harf('A')), 'soluk_harf.png');
    expect(_resim(tester, find.byKey(const Key('daragaci'))), '7601.png');
    expect(_yazi(tester, 'puan'), '5000');

    // Soluk düğmeye basmak bir şey yapmaz.
    await bas(tester, _harf('A'));
    expect(_yazi(tester, 'puan'), '5000');

    for (final harf in 'TEKİN'.split('')) {
      await bas(tester, _harf(harf));
    }
    expect(_yazi(tester, 'sozcuk'), 'T E K İ N');
    expect(_yazi(tester, 'puan'), '5000');
    expect(_resim(tester, _basla), '5505.png');
    expect(_resim(tester, _harf('B')), 'soluk_harf.png');

    // Soluk harfe tıklamak odağı Başla'dan almaz.
    await bas(tester, _harf('B'));
    expect(_resim(tester, _basla), '5505.png');

    await bas(tester, _basla);
    expect(_yazi(tester, 'puan'), '10000');
    expect(_yazi(tester, 'sozcuk'), '_ _ _ _ _');
  });

  testWidgets('sesler: başlama, yanlış, doğru, kaybetme', (tester) async {
    await ac(tester);
    final boylar = <int>[];
    await tester.runAsync(() async {
      for (final no in [1, 4, 2, 3]) {
        boylar.add((await rootBundle.load('assets/ses/MT$no.WAV')).lengthInBytes);
      }
    });
    await bas(tester, _basla);
    await bas(tester, _harf('A'));
    await bas(tester, _harf('T'));
    for (final harf in 'BCÇDFGĞH'.split('')) {
      await bas(tester, _harf(harf));
    }
    expect(_yazi(tester, 'puan'), '0');
    expect(_resim(tester, find.byKey(const Key('daragaci'))), '7609.png');
    expect(_resim(tester, _basla), '5505.png');
    expect(sesBoylari(), [boylar[0], boylar[1], boylar[2], for (var i = 0; i < 7; i++) boylar[1], boylar[3]]);
  });

  testWidgets('Enter oyun yokken başlatır, oyun sürerken pencereyi kapatır; harf tuşu etkisiz', (tester) async {
    await ac(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_yazi(tester, 'sozcuk'), '_ _ _ _ _');

    await tester.sendKeyEvent(LogicalKeyboardKey.keyT, character: 't');
    await tester.pumpAndSettle();
    expect(_yazi(tester, 'sozcuk'), '_ _ _ _ _');
    expect(cagrilar.where((c) => c.method == 'kapat'), isEmpty);

    await bas(tester, _harf('T'));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(cagrilar.where((c) => c.method == 'kapat'), hasLength(1));
  });

  testWidgets('Oyun Kelimeleri kaynağı seçer ve seçim hatırlanır', (tester) async {
    await ac(tester);
    final ana = find.byKey(const Key('oyun-ana')), kullanici = find.byKey(const Key('oyun-kullanici'));
    await bas(tester, _sozluk);
    expect(find.text('Oyun Kelimeleri'), findsOneWidget);
    expect(find.text('Ana Sözlükten'), findsOneWidget);
    for (final yazi in ['Oyun Kelimeleri', 'Ana Sözlükten', 'Kullanıcı Sözlükten']) {
      final cizilen = tester.widget<RichText>(find.descendant(of: find.text(yazi), matching: find.byType(RichText)));
      expect(cizilen.text.style!.decoration, isNot(TextDecoration.underline), reason: yazi);
    }
    expect(_resim(tester, ana), '7201.png');
    expect(_resim(tester, kullanici), '7200.png');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(_resim(tester, ana), '7200.png');
    expect(_resim(tester, kullanici), '7201.png');

    await bas(tester, find.byKey(const Key('dugme501')));
    expect(find.text('Oyun Kelimeleri'), findsNothing);
    await bas(tester, _basla);
    expect(kaynaklar, [OyunKaynagi.kullaniciSozlugu]);
  });

  testWidgets('seçilen sözcük listeden gelir', (tester) async {
    await tester.runAsync(() async {
      for (final kaynak in OyunKaynagi.values) {
        final liste = (await rootBundle.loadString('assets/veri/${kaynak.dosya}.txt')).split('\n');
        expect(liste, contains(await oyunSozcuguSec(kaynak)));
      }
    });
  });
}
