import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moonstar_retro/arayuz/onay_kutusu.dart';
import 'package:moonstar_retro/arayuz/win31_liste.dart';
import 'package:moonstar_retro/denetim/metin_alani.dart';
import 'package:moonstar_retro/denetim/pencereler/karakter_listesi.dart';
import 'package:moonstar_retro/denetim/veri_klasoru.dart';
import 'package:moonstar_retro/dil/dil_deposu.dart';
import 'package:moonstar_retro/klavye/klavye.dart';
import 'package:moonstar_retro/klavye/klavye_pencereleri.dart';
import 'package:moonstar_retro/main.dart';
import 'package:moonstar_retro/pencereler/pencere_yonetimi.dart';
import 'package:moonstar_retro/sozluk/sozluk_deposu.dart';

const _bos = (shift: false, capsLock: false, alt: false);
const _shift = (shift: true, capsLock: false, alt: false);
const _caps = (shift: false, capsLock: true, alt: false);
const _shiftCaps = (shift: true, capsLock: true, alt: false);
const _alt = (shift: false, capsLock: false, alt: true);

String _satir(KlavyeDuzeni d, int bas, int sayi, TusDurumu durum) =>
    [for (var i = bas; i < bas + sayi; i++) d.karakter(i, durum)].join();

void main() {
  final k = Klavye.ortak;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await DilDeposu.yukle();
    await SozlukDeposu.yukle();
  });
  setUp(k.sifirla);

  Future<void> ac(WidgetTester t, Pencere pencere) async {
    rootBundle.clear();
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = pencere.boyut * 2;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async => c.method == 'Clipboard.getData' ? {'text': ''} : null,
    );
    // Yerel kod yokmuş gibi: pencereler aynı pencerede üst üste açılır.
    for (final kanal in [pencereKanali, klavyeKanali]) {
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(kanal, (_) => throw MissingPluginException());
    }
    addTearDown(() {
      for (final kanal in [SystemChannels.platform, pencereKanali, klavyeKanali]) {
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(kanal, null);
      }
    });
    await t.pumpWidget(MoonStarUygulamasi(pencere: pencere));
    await t.pumpAndSettle();
  }

  Future<void> bas(
    WidgetTester t,
    LogicalKeyboardKey tus, {
    List<LogicalKeyboardKey> ile = const [],
    String karakter = '?',
  }) async {
    for (final i in ile) {
      await t.sendKeyDownEvent(i);
    }
    await t.sendKeyEvent(tus, character: karakter);
    for (final i in ile.reversed) {
      await t.sendKeyUpEvent(i);
    }
    await t.pump();
  }

  Future<void> dugme(WidgetTester t, int no) async {
    await t.tap(find.byKey(Key('dugme$no')).last);
    await t.pumpAndSettle();
  }

  group('düzenler referans/windows98/klavye-*.png ile aynı', () {
    test('Türkçe Q', () {
      final q = k.duzenler[1];
      expect(q.ad, 'Türkçe Q-Klavye');
      expect(_satir(q, 0, 13, _bos), '"1234567890*-');
      expect(_satir(q, 13, 12, _bos), 'qwertyuıopğü');
      expect(_satir(q, 25, 12, _bos), 'asdfghjklşi,');
      expect(_satir(q, 37, 11, _bos), '<zxcvbnmöç.');
      expect(_satir(q, 0, 13, _shift), "é!'^+%&/()=?_");
      expect(_satir(q, 25, 12, _shift), 'ASDFGHJKLŞİ;');
      // CapsLock simgelere dokunmaz, Shift ile birlikte küçük harf verir.
      expect(_satir(q, 25, 12, _caps), 'ASDFGHJKLŞİ,');
      expect(_satir(q, 25, 12, _shiftCaps), 'asdfghjklşi;');
      expect(_satir(q, 0, 5, _alt), '¤¡ø#\$');
      expect(_satir(q, 0, 5, (shift: true, capsLock: true, alt: true)), '×¢\$£ñ');
    });

    test('Türkçe F ve İngilizce Q', () {
      expect(_satir(k.duzenler[0], 13, 12, _bos), 'fgğıodrnhpqw');
      expect(_satir(k.duzenler[0], 25, 12, _shift), 'UİEAÜTKMLYŞX');
      expect(_satir(k.duzenler[2], 13, 12, _bos), 'qwertyuiop[]');
      expect(_satir(k.duzenler[2], 13, 12, _shift), 'QWERTYUIOP{}');
    });
  });

  group('yazı kutusunda', () {
    String metin(WidgetTester t) => t.widget<TextField>(find.byType(TextField).first).controller!.text;

    testWidgets('tuşlar programın klavyesine göre yazar, Ctrl+F1 ikinciye geçer', (t) async {
      await ac(t, Pencere.turkceIngilizce);
      // Yazılınca liste aranıyor; başlangıçta kutu boş.
      expect(metin(t), '');
      await bas(t, LogicalKeyboardKey.quote);
      await bas(t, LogicalKeyboardKey.semicolon);
      expect(metin(t), 'iş');

      await bas(t, LogicalKeyboardKey.f1, ile: [LogicalKeyboardKey.controlLeft]);
      expect(k.etkin.ad, 'Türkçe F-Klavye');
      await bas(t, LogicalKeyboardKey.keyS);
      expect(metin(t), 'işi');
    });

    testWidgets('Shift, Alt ve bilgisayara bırakılan tuşlar', (t) async {
      await ac(t, Pencere.turkceIngilizce);
      await bas(t, LogicalKeyboardKey.quote, ile: [LogicalKeyboardKey.shiftLeft]);
      await bas(t, LogicalKeyboardKey.keyA, ile: [LogicalKeyboardKey.altLeft]);
      expect(metin(t), 'İâ');
      await bas(t, LogicalKeyboardKey.keyA, ile: [LogicalKeyboardKey.altRight]);
      await bas(t, LogicalKeyboardKey.keyA, ile: [LogicalKeyboardKey.metaLeft]);
      await bas(t, LogicalKeyboardKey.keyA, ile: [LogicalKeyboardKey.controlLeft]);
      await bas(t, LogicalKeyboardKey.numpad1);
      // Birleşen ^: bilgisayar kendisi "â" yapacak.
      await bas(t, LogicalKeyboardKey.digit3, ile: [LogicalKeyboardKey.shiftLeft], karakter: '');
      expect(metin(t), 'İâ');
    });

    testWidgets('birleşmekte olan harfe dokunmaz', (t) async {
      await ac(t, Pencere.turkceIngilizce);
      final kutu = t.widget<TextField>(find.byType(TextField).first).controller!;
      kutu.value = const TextEditingValue(
        text: 'k^',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 1, end: 2),
      );
      await bas(t, LogicalKeyboardKey.keyA);
      expect(kutu.text, 'k^');
    });

    testWidgets('seçili yazının yerine yazar', (t) async {
      await ac(t, Pencere.turkceIngilizce);
      final kutu = t.widget<TextField>(find.byType(TextField).first).controller!;
      kutu.value = const TextEditingValue(text: 'kitap', selection: TextSelection(baseOffset: 1, extentOffset: 4));
      await bas(t, LogicalKeyboardKey.keyU);
      expect(kutu.text, 'kup');
      expect(kutu.selection, const TextSelection.collapsed(offset: 2));
    });

    testWidgets('editörde de geçerli', (t) async {
      await ac(t, Pencere.denetim);
      await bas(t, LogicalKeyboardKey.semicolon);
      await bas(t, LogicalKeyboardKey.keyI);
      expect(t.widget<MetinAlani>(find.byType(MetinAlani)).denetleyici.text, 'şı');
    });

    test('ISO klavyeli Mac: köşe tuşları yer değiştirir', () {
      expect(k.tusYeri(PhysicalKeyboardKey.backquote), 0);
      k.isoMac = true;
      expect(k.tusYeri(PhysicalKeyboardKey.intlBackslash), 0);
      expect(k.tusYeri(PhysicalKeyboardKey.backquote), 37);
      expect(k.tusYeri(PhysicalKeyboardKey.space), -1);
    });
  });

  group('Klavye Seçimi', () {
    int secili(WidgetTester t, int liste) => t.widget<Win31Liste>(find.byKey(Key('klavye$liste'))).seciliIndeks!;
    Future<void> sec(WidgetTester t, int liste, String ad) async {
      await t.tap(find.descendant(of: find.byKey(Key('klavye$liste')), matching: find.text(ad)));
      await t.pumpAndSettle();
    }

    testWidgets('açılışta orijinaldeki seçim, odak Edit düğmesinde', (t) async {
      await ac(t, Pencere.klavye);
      expect((secili(t, 1), secili(t, 2)), (1, 0));
      final edit = t.widget<Image>(
        find.descendant(of: find.byKey(const Key('dugme506')), matching: find.byType(Image)),
      );
      expect('${edit.image}', contains('5506.png'));
      expect(find.text('CTRL+F1 tuşu ile yapılır'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('Tamam saklar ve birinciye döner, İptal saklamaz', (t) async {
      await ac(t, Pencere.klavye);
      k.degistir();
      await sec(t, 1, 'İngilizce Q-Klavye');
      await dugme(t, 2);
      expect((k.birinci, k.ikincide), (1, true));

      await ac(t, Pencere.klavye);
      await sec(t, 1, 'İngilizce Q-Klavye');
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await sec(t, 2, 'İngilizce Q-Klavye');
      await dugme(t, 501);
      expect((k.birinci, k.ikinci, k.ikincide), (0, 2, false));
    });

    testWidgets('Edit 1. klavyenin tuşlarını açar; tuşa basınca karakteri değişir', (t) async {
      await ac(t, Pencere.klavye);
      t.view.physicalSize = const Size(1200, 720);
      await t.pumpAndSettle();
      await dugme(t, 506);
      expect(find.byType(KlavyeTuslari), findsOneWidget);
      expect(t.widget<OnayKutusu>(find.byKey(const Key('CapsLock'))).secili, isTrue);
      await t.tap(find.byKey(const Key('CapsLock')));
      await t.pumpAndSettle();

      // Q tuşu
      await t.tap(find.byKey(const Key('tus13')));
      await t.pumpAndSettle();
      expect(t.widget<KarakterListesi>(find.byType(KarakterListesi)).ilkKod, 'q'.codeUnitAt(0));
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      // İptal yok: Esc de seçileni kabul eder.
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.byType(KarakterListesi), findsNothing);
      expect(k.duzenler[1].karakter(13, _bos), 'r');
      expect(k.duzenler[1].karakter(13, _shift), 'Q');

      await dugme(t, 501);
      expect(find.byType(KlavyeTuslari), findsNothing);
      expect(find.byType(KlavyeSecimi), findsOneWidget);
    });

    testWidgets('editörün menüsünden editörün içinde açılır', (t) async {
      await ac(t, Pencere.denetim);
      await t.tap(find.text('Opsiyonlar'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('Klavye Seçimi')));
      await t.pumpAndSettle();
      expect(find.byType(KlavyeSecimi), findsOneWidget);
      await sec(t, 1, 'Türkçe F-Klavye');
      await dugme(t, 506);
      expect(find.text('Türkçe F-Klavye'), findsNWidgets(3), reason: 'iki liste ve başlık');
      await t.tap(find.byKey(const Key('tus0')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(t.getSize(find.byType(KarakterListesi)), const Size(680, 712), reason: 'küçülmeden sığar');
      // Seçili karaktere çift tıklamak kapatır.
      final kutu = t.getTopLeft(find.byKey(const Key('karakterler'))) + const Offset(50, 90);
      await t.tapAt(kutu);
      await t.pump(const Duration(milliseconds: 50));
      await t.tapAt(kutu);
      await t.pumpAndSettle();
      expect(find.byType(KarakterListesi), findsNothing);
      expect(k.duzenler[0].karakter(0, _bos), 'A');
      await dugme(t, 501);
      await dugme(t, 501);
      expect(find.byType(KlavyeSecimi), findsNothing);
      await bas(t, LogicalKeyboardKey.backquote);
      expect(t.widget<MetinAlani>(find.byType(MetinAlani)).denetleyici.text, 'A');
    });
  });

  test('değişiklikler dosyada saklanır, bozuk dosya yok sayılır', () async {
    final klasor = Directory.systemTemp.createTempSync('klavye');
    addTearDown(() => klasor.deleteSync(recursive: true));
    k.sifirla(VeriKlasoru(klasor));
    k
      ..sec(2, 1)
      ..ata(k.duzenler[2], 13, _bos, 'ş')
      ..degistir();
    final dosya = File('${klasor.path}/klavye.json');
    for (var i = 0; i < 100 && !(dosya.existsSync() && dosya.readAsStringSync().contains('"ikincide": true')); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    k.sifirla(VeriKlasoru(klasor));
    expect(k.birinci, 1);
    await k.yukle();
    expect((k.birinci, k.ikinci, k.ikincide), (2, 1, true));
    expect(k.duzenler[2].karakter(13, _bos), 'ş');

    dosya.writeAsStringSync(
      jsonEncode({
        'birinci': 7,
        'ikinci': 'x',
        'duzenler': [
          3,
          ['kısa'],
        ],
      }),
    );
    k.sifirla(VeriKlasoru(klasor));
    await k.yukle();
    expect((k.birinci, k.ikinci), (1, 0));
    expect(_satir(k.duzenler[1], 13, 6, _bos), 'qwerty');
  });

  test('yeni pencere, dosyaya henüz yazılmamış son ayarla başlar', () async {
    final klasor = Directory.systemTemp.createTempSync('klavye');
    addTearDown(() => klasor.deleteSync(recursive: true));
    File('${klasor.path}/klavye.json').writeAsStringSync(jsonEncode({'birinci': 0}));
    final haberci = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => haberci.setMockMethodCallHandler(klavyeKanali, null));

    haberci.setMockMethodCallHandler(
      klavyeKanali,
      (c) async => c.method == 'son' ? jsonEncode({'birinci': 2}) : c.method == 'isoMac',
    );
    k.sifirla(VeriKlasoru(klasor));
    await k.yukle();
    expect((k.birinci, k.isoMac), (2, true));

    haberci.setMockMethodCallHandler(klavyeKanali, (c) async => c.method == 'isoMac' ? false : null);
    k.sifirla(VeriKlasoru(klasor));
    await k.yukle();
    expect(k.birinci, 0, reason: 'program yeni açıldı, ayar dosyada');
  });
}
