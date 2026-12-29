import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:moonstar_retro/arayuz/pencere_dugmesi.dart';
import 'package:moonstar_retro/arayuz/win31_liste.dart';
import 'package:moonstar_retro/denetim/denetim_verisi.dart';
import 'package:moonstar_retro/denetim/metin_alani.dart';
import 'package:moonstar_retro/denetim/pencereler/yardim.dart';
import 'package:moonstar_retro/denetim/veri_klasoru.dart';
import 'package:moonstar_retro/dil/dil_deposu.dart';
import 'package:moonstar_retro/dil/dil_motoru.dart';
import 'package:moonstar_retro/main.dart';
import 'package:moonstar_retro/pencereler/pencere_yonetimi.dart';
import 'package:moonstar_retro/sozluk/sozluk_deposu.dart';

void main() {
  final cagrilar = <MethodCall>[];
  var pano = '';

  /// "dosyaAc" ve "dosyaFarkliYaz"ın yanıtı.
  Object? secilenDosya;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await DilDeposu.yukle();
    await SozlukDeposu.yukle();
  });

  Future<void> ac(WidgetTester t, String metin) async {
    cagrilar.clear();
    // Önceki testin yarım kalan okuması saklanmasın.
    rootBundle.clear();
    pano = metin;
    secilenDosya = null;
    final mesajci = t.binding.defaultBinaryMessenger;
    mesajci.setMockMethodCallHandler(pencereKanali, (c) async {
      cagrilar.add(c);
      return switch (c.method) {
        'dosyaAc' || 'dosyaFarkliYaz' => secilenDosya,
        'dosyaYaz' => true,
        'fontlar' => ['Arial', 'Courier New', 'Times New Roman'],
        _ => null,
      };
    });
    mesajci.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      switch (c.method) {
        case 'Clipboard.getData':
          return {'text': pano};
        case 'Clipboard.setData':
          pano = (c.arguments as Map)['text'] as String;
        case 'Clipboard.hasStrings':
          return {'value': pano.isNotEmpty};
      }
      return null;
    });
    addTearDown(() {
      mesajci
        ..setMockMethodCallHandler(pencereKanali, null)
        ..setMockMethodCallHandler(SystemChannels.platform, null);
    });
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = Pencere.denetim.boyut * 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MoonStarUygulamasi(pencere: Pencere.denetim));
    await t.pumpAndSettle();
  }

  EditorDenetleyicisi alan(WidgetTester t) => t.widget<MetinAlani>(find.byType(MetinAlani)).denetleyici;
  String secili(WidgetTester t) => alan(t).selection.textInside(alan(t).text);
  void imlec(WidgetTester t, int bas, [int? son]) =>
      alan(t).selection = TextSelection(baseOffset: bas, extentOffset: son ?? bas);

  Future<void> menu(WidgetTester t, String ust, String oge) async {
    await t.tap(find.text(ust));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key(oge)));
    await t.pumpAndSettle();
  }

  Future<void> dugme(WidgetTester t, int no) async {
    await t.tap(find.byKey(Key('dugme$no')).last);
    await t.pumpAndSettle();
  }

  Future<void> tus(WidgetTester t, LogicalKeyboardKey tus, {LogicalKeyboardKey? ile}) async {
    if (ile != null) await t.sendKeyDownEvent(ile);
    await t.sendKeyEvent(tus);
    if (ile != null) await t.sendKeyUpEvent(ile);
    await t.pumpAndSettle();
  }

  bool etkin(WidgetTester t, int no) => t.widget<PencereDugmesi>(find.byKey(Key('dugme$no')).last).etkin;

  List<String> listedekiler(WidgetTester t, [Key? key]) {
    final l = t.widget<Win31Liste>(key == null ? find.byType(Win31Liste).last : find.byKey(key));
    return [for (var i = 0; i < l.ogeSayisi; i++) l.ogeOlustur(i)];
  }

  List<int> sesler() => [
    for (final c in cagrilar)
      if (c.method == 'ses') (c.arguments as Uint8List).length,
  ];

  /// Dosya komutları yalnız yerel kodu yazılmış platformlarda.
  Future<void> platformda(TargetPlatform platform, Future<void> Function() islem) async {
    debugDefaultTargetPlatformOverride = platform;
    try {
      await islem();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  Future<bool?> kapatmaIstegi(WidgetTester t) async {
    bool? yanit;
    t.binding.defaultBinaryMessenger.handlePlatformMessage(
      pencereKanali.name,
      pencereKanali.codec.encodeMethodCall(const MethodCall('kapatmaIstegi')),
      (veri) => yanit = pencereKanali.codec.decodeEnvelope(veri!) as bool?,
    );
    await t.pumpAndSettle();
    return yanit;
  }

  testWidgets('panodaki metinle açılır, çıkarken metni panoya koyar', (t) async {
    await ac(t, 'Eve geldim\r\nGittim');
    expect(alan(t).text, 'Eve geldim\nGittim');
    expect(cagrilar.last.arguments, 'MoonStar Türkçe Denetim Editörü - [isimsiz]');
    imlec(t, 0);
    await tus(t, LogicalKeyboardKey.keyQ, ile: LogicalKeyboardKey.controlLeft);
    pano = '';
    // Değişen metin sorulur: İptal kapatmaz, Hayır kaydetmeden kapatır.
    await t.enterText(find.byType(TextField), 'Eve gittim');
    await menu(t, 'Dosya', 'Editör Çıkışı');
    expect(find.text('Kayıt edilecek mi ?'), findsOneWidget);
    await dugme(t, 2);
    expect(cagrilar.where((c) => c.method == 'kapat'), isEmpty);
    await menu(t, 'Dosya', 'Editör Çıkışı');
    await dugme(t, 504);
    expect(cagrilar.last.method, 'kapat');
    expect(pano, 'Eve gittim');
  });

  testWidgets('yeni dosyadan ve pencere kapandıktan sonra yazı yine metne gider', (t) async {
    await ac(t, 'Eve geldim');
    void yaz(String metin) {
      t.testTextInput.updateEditingValue(
        TextEditingValue(
          text: metin,
          selection: TextSelection.collapsed(offset: metin.length),
        ),
      );
    }

    await menu(t, 'Dosya', 'Yeni Dosya');
    expect(alan(t).text, '');
    expect(t.testTextInput.hasAnyClients, isTrue);
    yaz('ev');
    await t.pumpAndSettle();
    expect(alan(t).text, 'ev');
    await menu(t, 'Metin', 'Denetim Opsiyonlar');
    await tus(t, LogicalKeyboardKey.escape);
    expect(t.testTextInput.hasAnyClients, isTrue);
    yaz('evde');
    await t.pumpAndSettle();
    expect(alan(t).text, 'evde');
  });

  testWidgets('fareyle açılan menü Esc ile kapanır, klavye metne döner', (t) async {
    await ac(t, 'Eve geldim');
    imlec(t, 3);
    await t.tap(find.text('Dosya'));
    await t.pumpAndSettle();
    await tus(t, LogicalKeyboardKey.escape);
    expect(find.byKey(const Key('Yeni Dosya')), findsNothing);
    expect(t.testTextInput.hasAnyClients, isTrue);
    await tus(t, LogicalKeyboardKey.backspace);
    expect(alan(t).text, 'Ev geldim');
    await platformda(TargetPlatform.macOS, () async {
      secilenDosya = {'yol': '/x/yeni.txt', 'ad': 'yeni.txt'};
      await menu(t, 'Dosya', 'Dosya Kaydetme');
      await tus(t, LogicalKeyboardKey.backspace);
    });
    expect(alan(t).text, 'E geldim');
  });

  testWidgets('her iletişim penceresi Esc ile kapanır', (t) async {
    await ac(t, 'Eve geldim');
    imlec(t, 0);
    for (final (ust, oge) in [
      ('Edit', 'Paragraf sıralama'),
      ('Bul', 'Bul'),
      ('Bul', 'Değiştir'),
      ('Metin', 'Denetim Opsiyonlar'),
      ('Metin', 'Kullanıcı sözlük'),
      ('Metin', 'Kontrol sözlük'),
      ('Metin', 'Leb demeden (Türkçe)'),
      ('Metin', 'Leb demeden (İngilizce)'),
      ('Metin', 'Eş Anlamlı kelimeler'),
      ('Metin', 'Türkçe -> İngilizce'),
      ('Metin', 'İngilizce -> Türkçe'),
      ('Metin', 'Metin İstatistik'),
      ('Opsiyonlar', 'Karakter Listesi'),
      ('Opsiyonlar', 'Genel tanımlar'),
      ('Yardım', 'İçerik'),
    ]) {
      await menu(t, ust, oge);
      expect(find.byKey(const Key('iletisimKapat')), findsOneWidget, reason: oge);
      await tus(t, LogicalKeyboardKey.escape);
      expect(find.byKey(const Key('iletisimKapat')), findsNothing, reason: oge);
    }
    await menu(t, 'Opsiyonlar', 'Genel tanımlar');
    await dugme(t, 514);
    await tus(t, LogicalKeyboardKey.escape);
    expect(find.text('Font ismi:'), findsNothing);
    await tus(t, LogicalKeyboardKey.escape);
    expect(find.byKey(const Key('iletisimKapat')), findsNothing);
  });

  for (final platform in [TargetPlatform.macOS, TargetPlatform.windows]) {
    testWidgets('${platform.name}: kapatmaktan vazgeçince odak metne döner', (t) async {
      await platformda(platform, () async {
        await ac(t, '');
        for (final k in [LogicalKeyboardKey.keyE, LogicalKeyboardKey.keyV]) {
          await tus(t, k);
          await t.pump(const Duration(seconds: 1));
        }
        expect(alan(t).text, 'ev');
        expect(await kapatmaIstegi(t), isNull);
        expect(find.text('Kayıt edilecek mi ?'), findsOneWidget);
        await tus(t, LogicalKeyboardKey.escape);
        expect(find.text('Kayıt edilecek mi ?'), findsNothing);
        expect(t.widget<MetinAlani>(find.byType(MetinAlani)).odak.hasFocus, isTrue, reason: 'odak');
        await tus(t, LogicalKeyboardKey.keyZ, ile: LogicalKeyboardKey.controlLeft);
        expect(alan(t).text, 'e');
      });
    });
  }

  testWidgets('pencerenin kapatma düğmesi de sorar', (t) async {
    await ac(t, 'Eve geldim');
    expect(await kapatmaIstegi(t), isTrue);
    await t.enterText(find.byType(TextField), 'Eve gittim');
    expect(await kapatmaIstegi(t), isNull, reason: 'yanıt soruya bağlı');
    expect(find.text('Kayıt edilecek mi ?'), findsOneWidget);
    expect(await kapatmaIstegi(t), isFalse, reason: 'ikinci istek ikinci soruyu açmaz');
    expect(find.text('Kayıt edilecek mi ?'), findsOneWidget);
    await dugme(t, 504);
  });

  group('Denetle', () {
    testWidgets('hatalı sözcükte durur; Değiştir, Devam, sonuna kadar', (t) async {
      await ac(t, 'naber nasilsin nasılsın? xqz ev xqz geldi');
      imlec(t, 0);
      await tus(t, LogicalKeyboardKey.f5);
      expect(find.text('Hatalı veya Bilinmeyen Sözcük'), findsOneWidget);
      expect(secili(t), 'naber');
      expect(listedekiler(t), ['Haber']);
      await dugme(t, 516);
      expect(alan(t).text, startsWith('Haber nasilsin'));
      expect(secili(t), 'nasilsin');
      expect(listedekiler(t), hasLength(9));
      // Enter Değiştir'dir; seçili öneri konur.
      for (var i = 0; i < 8; i++) {
        await tus(t, LogicalKeyboardKey.arrowUp);
      }
      await tus(t, LogicalKeyboardKey.enter);
      expect(alan(t).text, startsWith('Haber asilsin nasılsın?'));
      expect(secili(t), 'xqz');
      expect(etkin(t, 516), isFalse, reason: 'öneri yok');
      await dugme(t, 513);
      expect(find.text('Hatalı veya Bilinmeyen Sözcük'), findsNothing, reason: 'geçilen sözcük yeniden sorulmaz');
      expect(alan(t).text, 'Haber asilsin nasılsın? xqz ev xqz geldi');
    });

    testWidgets('Dur ve Esc bitirir, metin değişmez', (t) async {
      await ac(t, 'xqz ev wqz');
      imlec(t, 0);
      await menu(t, 'Metin', 'Denetle');
      await dugme(t, 512);
      expect(find.text('Hatalı veya Bilinmeyen Sözcük'), findsNothing);
      imlec(t, 0);
      await tus(t, LogicalKeyboardKey.f5);
      await tus(t, LogicalKeyboardKey.escape);
      expect(find.text('Hatalı veya Bilinmeyen Sözcük'), findsNothing);
      expect(alan(t).text, 'xqz ev wqz');
      expect(secili(t), 'xqz');
    });

    testWidgets('noktalama hatası', (t) async {
      await ac(t, 'Eve geldi,gitti');
      imlec(t, 0);
      await tus(t, LogicalKeyboardKey.f5);
      expect(find.text('Noktalama Hatası'), findsOneWidget);
      expect(find.text('geldi,g'), findsOneWidget);
      expect(find.text('geldi, g'), findsOneWidget);
      await dugme(t, 516);
      expect(alan(t).text, 'Eve geldi, gitti');
      expect(find.text('Noktalama Hatası'), findsNothing);
    });

    testWidgets('Sözlük düğmesinden eklenen sözcük artık tanınır', (t) async {
      await ac(t, 'Eve plotlar geldi. Evde plot var');
      imlec(t, 5);
      await tus(t, LogicalKeyboardKey.f5);
      expect(secili(t), 'plotlar');
      await dugme(t, 511);
      expect(find.text('Yeni Kelime Ekleme'), findsOneWidget);
      await t.enterText(find.byKey(const Key('yeniKelime')), 'plot');
      await dugme(t, 501);
      expect(find.text('Türkçe Ses Uyumu'), findsOneWidget);
      expect(listedekiler(t, const Key('sesUyumu')), hasLength(12));
      await dugme(t, 501);
      expect(find.text('Sessiz Yumuşaması'), findsOneWidget);
      expect(find.text('plot, plod'), findsOneWidget);
      await dugme(t, 504);
      expect(t.widget<Text>(find.byKey(const Key('toplam'))).data, '2022');
      expect(etkin(t, 509), isTrue);
      await dugme(t, 509);
      expect(etkin(t, 509), isFalse, reason: 'kaydedildi');
      await dugme(t, 501);
      expect(find.text('Hatalı veya Bilinmeyen Sözcük'), findsNothing, reason: 'ikisi de tanındı');

      // Sil ve kaydetmeden çık: soru gelir.
      await menu(t, 'Metin', 'Kullanıcı sözlük');
      final liste = find.byKey(const Key('sozluk'));
      await t.enterText(find.descendant(of: find.byType(Stack), matching: find.byType(TextField)).last, 'plo');
      await t.pumpAndSettle();
      final l = t.widget<Win31Liste>(liste);
      expect(l.ogeOlustur(l.seciliIndeks!), 'plot');
      await dugme(t, 508);
      await dugme(t, 501);
      expect(find.text('Kullanıcı sözlükte değişiklik yapıldı !'), findsOneWidget);
      await dugme(t, 503);
      final motor = await DilDeposu.yukle();
      expect(motor.sozlukOgeleri(motor.kullanici), hasLength(2021));
    });

    testWidgets('pencere hatalı sözcüğü örtmez', (t) async {
      await ac(t, '${'Eve geldim\n' * 7}Eve gelen geldim gelen gelen gelen xqz geldi');
      imlec(t, 0);
      await tus(t, LogicalKeyboardKey.f5);
      expect(secili(t), 'xqz');
      final yer = t.state<MetinAlaniState>(find.byType(MetinAlani)).secimYeri()!;
      final pencere = t
          .getRect(find.text('Hatalı veya Bilinmeyen Sözcük'))
          .expandToInclude(t.getRect(find.byKey(const Key('dugme512'))));
      expect(pencere.overlaps(yer), isFalse, reason: '$pencere $yer');
    });

    testWidgets('ekranda görünmeyen hata kaydırılıp gösterilir', (t) async {
      await ac(t, '${'Eve geldim\n' * 80}Eve xqz geldi');
      imlec(t, 0);
      await tus(t, LogicalKeyboardKey.f5);
      final yer = t.state<MetinAlaniState>(find.byType(MetinAlani)).secimYeri()!;
      expect(t.getRect(find.byType(MetinAlani)).contains(yer.center), isTrue);
    });
  });

  testWidgets('kontrol sözlüğü: ekle, adlandır, Shift+F5 ile ara', (t) async {
    await ac(t, 'Evde kitap var. Kitabı okudum. Defter yok');
    imlec(t, 0);
    await menu(t, 'Metin', 'Kontrol sözlük');
    expect(etkin(t, 508), isFalse);
    await dugme(t, 507);
    await t.enterText(find.byKey(const Key('yeniKelime')), 'kitap');
    await dugme(t, 501);
    await dugme(t, 501);
    await dugme(t, 503);
    expect(listedekiler(t, const Key('sozluk')), ['kitap(b)']);
    await dugme(t, 501);
    await dugme(t, 503);
    expect(find.text('Kullanıcı Sözlük Değiştirme'), findsOneWidget, reason: 'adsız sözlüğe ad sorulur');
    await t.enterText(find.byType(TextField).last, 'dene');
    await tus(t, LogicalKeyboardKey.enter);
    expect(find.text('Kontrol Sözlük'), findsNothing);
    await tus(t, LogicalKeyboardKey.f5, ile: LogicalKeyboardKey.shiftLeft);
    expect(secili(t), 'kitap');
    await tus(t, LogicalKeyboardKey.f5, ile: LogicalKeyboardKey.shiftLeft);
    expect(secili(t), 'Kitabı');
    await tus(t, LogicalKeyboardKey.f5, ile: LogicalKeyboardKey.shiftLeft);
    expect(secili(t), 'Kitabı', reason: 'başka yok');
  });

  testWidgets('yazarken denetim: büyük harf ve yanlış sözcük ayrı ses', (t) async {
    await ac(t, 'Eve');
    final asil = [
      for (final n in [5, 6]) File('assets/ses/MT$n.WAV').lengthSync(),
    ];
    Future<void> yaz(String metin) async {
      await t.enterText(find.byType(TextField), metin);
      await t.pumpAndSettle();
    }

    await yaz('Eve ');
    expect(sesler(), isEmpty);
    await yaz('eve');
    await yaz('eve ');
    expect(sesler(), [asil[0]]);
    await yaz('Eve geldy');
    await yaz('Eve geldy\n');
    expect(sesler(), asil);
    await menu(t, 'Metin', 'Denetim Opsiyonlar');
    await t.tap(find.byKey(const Key('Yazarken denetim')));
    await dugme(t, 501);
    await yaz('Eve geldy');
    await yaz('Eve geldy ');
    expect(sesler(), asil);
  });

  group('Bul', () {
    testWidgets('sırayla bulur, bitince söyler', (t) async {
      await ac(t, 'ev Ev evde');
      imlec(t, 0);
      await tus(t, LogicalKeyboardKey.f3);
      expect(etkin(t, 515), isFalse);
      // Tıklamadan yazılan kutuya gider.
      t.testTextInput.enterText('EV');
      await t.pumpAndSettle();
      await tus(t, LogicalKeyboardKey.enter);
      expect(alan(t).selection, const TextSelection(baseOffset: 0, extentOffset: 2));
      await dugme(t, 515);
      expect(alan(t).selection.start, 3);
      await t.tap(find.byKey(const Key('Tek kelime bul')));
      await t.pumpAndSettle();
      await dugme(t, 515);
      expect(find.text('"EV"'), findsOneWidget);
      expect(find.text('bulunamadı.'), findsOneWidget);
      await dugme(t, 501);
      await dugme(t, 2);
      expect(find.byKey(const Key('aranan')), findsNothing);
    });

    testWidgets('değiştirir', (t) async {
      await ac(t, 'ev Ev EV evde');
      imlec(t, 0);
      await tus(t, LogicalKeyboardKey.f4);
      await t.enterText(find.byKey(const Key('aranan')), 'ev');
      await t.enterText(find.byKey(const Key('yeni')), 'iş');
      await t.pumpAndSettle();
      await dugme(t, 516);
      expect(alan(t).text, 'ev Ev EV evde', reason: 'ilk basışta yalnız bulur');
      await dugme(t, 516);
      expect(alan(t).text, 'iş Ev EV evde');
      expect(secili(t), 'Ev');
      await dugme(t, 517);
      expect(alan(t).text, 'iş İş İŞ işde');
    });

    testWidgets('Al ve bul imleçteki sözcüğü kutuya koyar', (t) async {
      await ac(t, 'kitap okudum');
      imlec(t, 2);
      await menu(t, 'Bul', 'Al ve bul');
      expect(
        t
            .widget<TextField>(find.descendant(of: find.byKey(const Key('aranan')), matching: find.byType(TextField)))
            .controller!
            .text,
        'kitap',
      );
    });
  });

  testWidgets('sözlük pencereleri imleçteki sözcükle açılır, Değiştir metne koyar', (t) async {
    await ac(t, 'Eve okad geldim');
    imlec(t, 6);
    await tus(t, LogicalKeyboardKey.f6);
    expect(find.text('Türkçe Leb Demeden ...'), findsOneWidget);
    expect(etkin(t, 516), isFalse);
    await t.enterText(find.byType(TextField).last, 'okal');
    await t.pumpAndSettle();
    await dugme(t, 516);
    expect(alan(t).text, 'Eve okaliptüs geldim');

    imlec(t, 1);
    await tus(t, LogicalKeyboardKey.f7);
    final es = listedekiler(t, const Key('esAnlamlilar'));
    await dugme(t, 516);
    expect(alan(t).text, '${es.first} okaliptüs geldim');

    imlec(t, alan(t).text.length);
    await tus(t, LogicalKeyboardKey.f8);
    expect(find.text('Türkçe İngilizce Sözlük'), findsOneWidget);
    expect(listedekiler(t, const Key('solListe')), contains('gelmek'));
    await tus(t, LogicalKeyboardKey.escape);
    expect(find.text('Türkçe İngilizce Sözlük'), findsNothing);
  });

  testWidgets('Edit menüsü', (t) async {
    await ac(t, 'ışık\nşu\nçay');
    imlec(t, 0);
    await tus(t, LogicalKeyboardKey.keyQ, ile: LogicalKeyboardKey.controlLeft);
    expect(alan(t).text, startsWith('Işık'), reason: 'seçim yoksa imleçteki harf');
    imlec(t, 0, 4);
    await menu(t, 'Edit', 'Büyük harf');
    expect(alan(t).text, startsWith('IŞIK\n'));
    await tus(t, LogicalKeyboardKey.keyW, ile: LogicalKeyboardKey.controlLeft);
    expect(alan(t).text, startsWith('ışık\n'));

    imlec(t, 0);
    await menu(t, 'Edit', 'Paragraf sıralama');
    await dugme(t, 501);
    expect(alan(t).text, 'çay\nışık\nşu');
    imlec(t, 1, 6);
    await menu(t, 'Edit', 'Tek paragraf yap');
    expect(alan(t).text, 'çay ışık\nşu', reason: 'yalnız seçilen paragraflar');

    imlec(t, 0, 4);
    await menu(t, 'Edit', 'Kes');
    expect((alan(t).text, pano), ('ışık\nşu', 'çay '));
    imlec(t, 4);
    await menu(t, 'Edit', 'Yapıştır');
    expect(alan(t).text, 'ışıkçay \nşu');
    await t.pump(const Duration(seconds: 1));
    await menu(t, 'Edit', 'İptal et');
    expect(alan(t).text, isNot('ışıkçay \nşu'));

    // Tab metne girer.
    imlec(t, 0);
    await tus(t, LogicalKeyboardKey.tab);
    expect(alan(t).text, startsWith('\t'));
  });

  testWidgets('menü klavyeyle: F10, oklar, altı çizili harf, Esc', (t) async {
    await ac(t, 'Eve geldim');
    await tus(t, LogicalKeyboardKey.f10);
    expect(find.byKey(const Key('Yeni Dosya')), findsOneWidget);
    await tus(t, LogicalKeyboardKey.arrowRight);
    expect(find.byKey(const Key('Kes')), findsOneWidget);
    await tus(t, LogicalKeyboardKey.escape);
    expect(find.byKey(const Key('Kes')), findsNothing);
    await tus(t, LogicalKeyboardKey.f10);
    for (var i = 0; i < 3; i++) {
      await tus(t, LogicalKeyboardKey.arrowRight);
    }
    await tus(t, LogicalKeyboardKey.keyM);
    expect(find.text('Toplam Paragraf'), findsOneWidget);
  });

  for (final (platform, satirSonu) in [(TargetPlatform.macOS, '\n'), (TargetPlatform.windows, '\r\n')]) {
    testWidgets('${platform.name}: dosya aç, kaydet, başka isimle kaydet, birleştir', (t) async {
      await platformda(platform, () async {
        await ac(t, '');
        final asil = File('../orijinal/TEST').readAsBytesSync();
        secilenDosya = {'yol': '/x/TEST', 'ad': 'TEST', 'veri': asil};
        await menu(t, 'Dosya', 'Dosya Açma');
        expect(alan(t).text, contains('Prof. Dr. İlter Akat'));
        expect(cagrilar.last.arguments, 'MoonStar Türkçe Denetim Editörü - [TEST]');

        imlec(t, 0);
        await tus(t, LogicalKeyboardKey.f8, ile: LogicalKeyboardKey.altLeft);
        expect(cagrilar.last.method, 'dosyaYaz');
        expect((cagrilar.last.arguments as Map)['yol'], '/x/TEST');
        expect(
          (cagrilar.last.arguments as Map)['veri'],
          asil.sublist(0, asil.length - 1),
          reason: 'kod sayfası korunur',
        );

        secilenDosya = {'yol': '/x/ek.txt', 'ad': 'ek.txt', 'veri': utf8.encode('Şimdi ')};
        await menu(t, 'Dosya', 'Dosya Birleştirme');
        expect(alan(t).text, startsWith('Şimdi '));

        // Kaydedilmemişken yeni dosya: Evet önce kaydeder.
        await menu(t, 'Dosya', 'Yeni Dosya');
        expect(find.text('TEST'), findsOneWidget);
        await dugme(t, 503);
        expect(cagrilar.where((c) => c.method == 'dosyaYaz'), hasLength(2));
        expect(alan(t).text, '');

        await t.enterText(find.byType(TextField), 'Eve geldim\nAli');
        secilenDosya = {'yol': '/x/yeni.txt', 'ad': 'yeni.txt'};
        await menu(t, 'Dosya', 'Dosya Kaydetme');
        final yazilan = cagrilar.lastWhere((c) => c.method == 'dosyaFarkliYaz').arguments as Map;
        expect(
          (yazilan['ad'], utf8.decode(yazilan['veri'] as Uint8List)),
          ('isimsiz.txt', 'Eve geldim${satirSonu}Ali'),
        );
        expect(cagrilar.last.arguments, 'MoonStar Türkçe Denetim Editörü - [yeni.txt]');

        secilenDosya = {
          'yol': '/x/a.doc',
          'ad': 'a.doc',
          'veri': Uint8List.fromList([1, 0, 2]),
        };
        await menu(t, 'Dosya', 'Dosya Açma');
        expect(find.text('Metin dosyası değil.'), findsOneWidget);
        await dugme(t, 501);
        expect(alan(t).text, 'Eve geldim\nAli');
      });
    });
  }

  testWidgets('istatistik, karakter listesi, yardım', (t) async {
    await ac(t, 'naber nasilsin nasılsın?\nffdkl\nfdslfkdsklf\nşn\n\nnasılsın\n\n');
    await tus(t, LogicalKeyboardKey.f9);
    for (final (ad, deger) in [
      ('Toplam Sayfa', '1'),
      ('Toplam Paragraf', '8'),
      ('Toplam Satır', '8'),
      ('Toplam Kelime', '7'),
      ('Toplam Harf', '50'),
      ('Dosya Boyu', '67'),
    ]) {
      expect(t.widget<Text>(find.byKey(Key(ad))).data, deger, reason: ad);
    }
    await dugme(t, 501);

    await menu(t, 'Opsiyonlar', 'Karakter Listesi');
    // Orijinal görüntüdeki seçim: ú = 163 = A3.
    await t.tapAt(t.getTopLeft(find.byKey(const Key('karakterler'))) + const Offset(3.5 * 40, 8.5 * 40));
    await t.pumpAndSettle();
    expect(t.widget<Text>(find.byKey(const Key('ascii'))).data, '163');
    expect(t.widget<Text>(find.byKey(const Key('hex'))).data, 'A3');
    await dugme(t, 501);

    await menu(t, 'Yardım', 'İçerik');
    await t.tap(find.text('Türkçe Denetim Editörü'));
    await t.pumpAndSettle();
    expect(find.textContaining('metin panoya otomatik olarak kopyalanacaktır'), findsOneWidget);
  });

  test('yardımdaki her bağın sayfası var', () {
    final sayfalar = yardimSayfalari(File('assets/veri/yardim.txt').readAsStringSync());
    for (final (i, s) in sayfalar.indexed) {
      for (final satir in s.satirlar.where((x) => x.startsWith('\t'))) {
        expect(yardimBagi(sayfalar, i, satir), isNotNull, reason: '${s.ad}: $satir');
      }
    }
    final editor = sayfalar.indexWhere((s) => s.ad == 'Türkçe Denetim Editörü');
    expect(sayfalar[yardimBagi(sayfalar, editor, '\tBul')!].ad, startsWith('Bul ve'));
    expect(File('assets/veri/yardim.txt').readAsStringSync(), File('../cikti/yardim.txt').readAsStringSync());
  });

  testWidgets('Genel Tanımlar ve Font metne uygulanır', (t) async {
    await ac(t, 'Eve geldim\nGittim');
    await menu(t, 'Opsiyonlar', 'Genel tanımlar');
    await t.tap(find.text('Paragraf işareti'));
    await dugme(t, 514);
    await t.tap(find.text('Arial').last);
    await t.tap(find.text('İtalik'));
    await tus(t, LogicalKeyboardKey.arrowDown);
    // Program kapatılırken soru üstte ve odakta açılır, İptal geri döner.
    await t.enterText(find.byType(TextField), 'Eve geldim\nGitti');
    await kapatmaIstegi(t);
    await tus(t, LogicalKeyboardKey.escape);
    expect(find.text('Kayıt edilecek mi ?'), findsNothing);
    expect(find.text('Font ismi:'), findsOneWidget);
    await tus(t, LogicalKeyboardKey.enter);
    expect(find.text('Font ismi:'), findsNothing);
    await dugme(t, 501);
    final m = t.widget<MetinAlani>(find.byType(MetinAlani));
    expect((m.yazi.fontFamily, m.yazi.fontWeight, m.paragrafIsareti), ('Arial', FontWeight.bold, true));
    expect(t.takeException(), isNull);
  });

  testWidgets('Heceleme: satır sonunda böler, metin değişmez, kapatılabilir', (t) async {
    const paragraf = 'Türkçe yazım denetimi kullanıcıların beğenisini kazandı, kitaplarımızdan okuduklarımız';
    final metin = List.filled(4, paragraf).join(' ');
    await ac(t, '$metin\nSon');
    final duzen = alan(t).duzen!;
    final kesik = duzen.kesikler.firstWhere((k) => k.yazi.endsWith('-'));
    expect(alan(t).text, '$metin\nSon');
    expect(kesik.yazi, '${metin[kesik.yer]}-');
    expect(kesik.secili, isFalse);

    // Alanın gösterdiği satırlar düzeninkilerle aynı, sözcük bölünmüş değil.
    final duzenleyici = t.state<EditableTextState>(find.byType(EditableText)).renderEditable;
    expect(duzenleyici.getLineAtOffset(TextPosition(offset: kesik.yer)).end, kesik.yer + 1);
    final sozcuk = duzenleyici.getWordBoundary(TextPosition(offset: kesik.yer));
    expect(sozcuk.start, lessThan(kesik.yer));
    expect(sozcuk.end, greaterThan(kesik.yer + 1));

    // Seçilince tireli harf de seçili çizilir.
    imlec(t, kesik.yer - 1, kesik.yer + 2);
    await t.pump();
    expect(duzen.kesikler.firstWhere((k) => k.yer == kesik.yer).secili, isTrue);
    expect(secili(t), metin.substring(kesik.yer - 1, kesik.yer + 2));

    final satir = t.state<MetinAlaniState>(find.byType(MetinAlani)).satirSayisi().metin;
    expect(satir, greaterThan(2));

    await menu(t, 'Opsiyonlar', 'Genel tanımlar');
    await t.tap(find.text('Heceleme'));
    await dugme(t, 501);
    expect(alan(t).duzen, isNull);
    expect(alan(t).text, '$metin\nSon');
    expect(t.takeException(), isNull);
  });

  test('ayarlar ve sözlükler klasöre yazılır, yeniden okunur', () async {
    final gecici = Directory.systemTemp.createTempSync('moonstar');
    addTearDown(() => gecici.deleteSync(recursive: true));
    final klasor = VeriKlasoru(Directory('${gecici.path}/veri'));
    final v = await DenetimVerisi.yukle(klasor);
    expect(await v.sozlukAdlari(), ['MTU']);
    expect(v.ayarlar.heceleme, isTrue);
    v.ayarlar
      ..sapka = 2
      ..heceleme = false;
    v.motor.sozcukEkle(v.kullanici.kayitlar, 'plot', SozcukTipi.cinsIsim, ek: 5);
    await v.sozlukKaydet(v.kullanici);
    await v.sozlukAc(v.kontrol, 'dene');
    v.motor.sozcukEkle(v.kontrol.kayitlar, 'kitap', SozcukTipi.cinsIsim, ek: 7, yumusar: true);
    await v.sozlukKaydet(v.kontrol);

    final y = await DenetimVerisi.yukle(klasor);
    expect((y.ayarlar.sapka, y.ayarlar.heceleme), (2, false));
    expect(y.motor.sozlukOgeleri(y.kullanici.kayitlar), hasLength(2022));
    expect((y.kontrol.ad, y.kontrol.kayitlar.length), ('dene', 2));
    expect(await y.sozlukAdlari(), ['dene', 'MTU']);

    File('${gecici.path}/veri/ayarlar.json').writeAsStringSync('{"sapka": 9, "enAzHarf": "x", bozuk');
    expect((await DenetimVerisi.yukle(klasor)).ayarlar.sapka, 1);
    // Motor testler arasında ortak.
    y.motor.kullanici = y.motor.asilKullanici();
  });
}
