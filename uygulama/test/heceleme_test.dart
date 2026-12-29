import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moonstar_retro/denetim/heceli_duzen.dart';
import 'package:moonstar_retro/dil/heceleme.dart';

void main() {
  final orijinal = jsonDecode(File('test/veri/heceleme.json').readAsStringSync()) as Map<String, Object?>;

  test('sözcükler orijinal programla aynı yerlerden bölünür', () {
    final sozcukler = (orijinal['sozcukler']! as Map).cast<String, List<Object?>>();
    expect(sozcukler.length, greaterThan(1400));
    for (final MapEntry(key: sozcuk, value: yerler) in sozcukler.entries) {
      expect(heceYerleri(sozcuk), yerler, reason: sozcuk);
    }
  });

  test('paragraflar orijinal programla aynı satırlara bölünür', () {
    for (final [genislik as int, metin as String, satirlar as List] in orijinal['paragraflar']! as List) {
      final bizim = [
        for (final s in satirlaraBol(metin, genislik.toDouble(), (_) => 1))
          metin.substring(s.bas, s.son) + (s.tire ? '-' : ''),
      ];
      expect(bizim, satirlar);
    }
  });

  test('yazı alanı tam bu satırları gösterir', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const yazi = TextStyle(fontSize: 10);
    final aile = TextPainter.computeWidth(
      text: const TextSpan(text: '👨‍👩‍👧', style: yazi),
      textDirection: TextDirection.ltr,
    );
    double en(String harf) => harf.length == 1 ? 10 : aile;
    final r = Random(4);
    for (final [_, metin as String, _] in orijinal['paragraflar']! as List) {
      for (final yasla in [true, false]) {
        final genislik = 100 + r.nextInt(300) + .5;
        final duzen = HeceliDuzen(yazi: yazi, genislik: genislik, ikiYanaYasla: yasla, secimStili: const TextStyle());
        // Uzun sözcük, noktalama dizisi, sekme ve çok birimli harf de bölünsün.
        final tam = '$metin\n\n${'.' * 60} ${'a.' * 40}  ab\tcd 👨‍👩‍👧${'👨‍👩‍👧' * 30}\n$metin   ';
        int sinir() => tam.characters.take(r.nextInt(tam.characters.length)).string.length;
        final secim = TextSelection(baseOffset: sinir(), extentOffset: sinir());
        final alan = TextPainter(text: duzen.diz(tam, secim, yazi), textDirection: TextDirection.ltr)
          ..layout(maxWidth: genislik + .5);
        expect(alan.plainText.length, tam.length);
        final baslar = <int>[];
        var yer = 0;
        for (final p in tam.split('\n')) {
          baslar.addAll([for (final s in satirlaraBol(p, genislik, en)) yer + s.bas]);
          yer += p.length + 1;
        }
        expect(alan.computeLineMetrics().length, duzen.satirSayisi(tam), reason: '$genislik $tam');
        for (final (i, b) in baslar.indexed) {
          expect(alan.getLineBoundary(TextPosition(offset: b)).start, b, reason: '$i $genislik $tam');
        }
        alan.dispose();
      }
    }
  });
}
