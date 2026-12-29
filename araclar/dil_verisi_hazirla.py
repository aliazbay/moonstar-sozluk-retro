#!/usr/bin/env python3
"""Dil motorunun (uygulama/lib/dil) verisini hazırlar.

Kullanım: python3 araclar/dil_verisi_hazirla.py orijinal uygulama

- MTU.TUR, MTU.TES, MTU.ING, MTU.SOZ olduğu gibi uygulama/assets/veri'ye
  kopyalanır; motor onları orijinal program gibi doğrudan okur.
- MTU.EXE'nin veri kesimindeki tablolar uygulama/lib/dil/dil_tablolari.dart
  dosyasına yazılır. Adresler kesim içi: kesim 6, dosyada 0x19e00.
- MTU.INI'deki klavye düzenleri de aynı dosyaya yazılır (aşağıda).

Harf tabloları (0x9ca iç kod -> karakter, 0xa8b karakter -> iç kod) dosyada
02 01 09 05 anahtarıyla XOR'lu durur. İç kod: alt 5 bit alfabe sırası, 0x20
şapka, 0x40 yabancı harf, 0x80 büyük harf.
"""
import os
import shutil
import struct
import sys

KESIM = 0x19E00
ANAHTAR = bytes([2, 1, 9, 5])

# MTU.INI'de üç klavye düzeni 0x60'tan başlar, her biri 0x1e0 bayt: 48 bayt US
# tuş kodu, 48 bayt Ctrl kodu, sonra 48'er sözcüklük dört katman. Sözcüğün alt
# baytı karakter, üst baytında 0x01 biti simge (yalnız Shift'e bakar).
# Katmanlar: küçük harf + Shift'li simge, büyük harf + Shift'siz simge, sonra
# ikisinin Alt'lı hâli.
DUZENLER, DUZEN_BOYU, TUS = 0x60, 0x1E0, 48


def main(kaynak, uygulama):
    exe = open(os.path.join(kaynak, 'MTU.EXE'), 'rb').read()
    bayt = lambda o, n: exe[KESIM + o:KESIM + o + n]
    soz = lambda o: struct.unpack_from('<H', exe, KESIM + o)[0]
    metin = lambda o: exe[KESIM + o:exe.index(b'\0', KESIM + o)].decode('cp857')

    coz = lambda o, n: bytes(b ^ ANAHTAR[(o - 0x9CA + i) % 4] for i, b in enumerate(bayt(o, n)))
    koddan, koda = coz(0x9CA, 0xC1), coz(0xA8B, 256)
    harfler = {}
    for k in range(256):
        c = bytes([k]).decode('cp857', 'ignore')
        if c.isalpha() and koda[k] < 0xFB or c == "'":
            harfler[c] = koda[k]
    kodlar = {i: bytes([b]).decode('cp857', 'ignore') for i, b in enumerate(koddan)}
    kodlar = {i: c for i, c in kodlar.items() if c in harfler and harfler[c] == i}

    alanlar = [metin(soz(0x15B7 + 2 * i)) for i in range(16, 48)]
    turler = [metin(soz(0x15CD + 2 * i)) for i in range(1, 5)]
    a = exe.index(b'to make \0')
    kisaltmalar = [metin(soz(0x1617 + 2 * i)) for i in range(64)]
    assert kisaltmalar[0] == 'to make ', (kisaltmalar[:3], a)

    d = lambda s: "'" + s.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$') + "'"
    dizi = lambda b: '[' + ', '.join(map(str, b)) + ']'
    with open(os.path.join(uygulama, 'lib/dil/dil_tablolari.dart'), 'w', encoding='utf-8') as f:
        f.write('// araclar/dil_verisi_hazirla.py üretti, elle değiştirme.\n'
                '// MTU.EXE veri kesimindeki tablolar.\nlibrary;\n\n')
        f.write('/// Karakter -> iç kod (0xa8b).\nconst harfKodlari = <String, int>{%s};\n\n'
                % ', '.join(f'{d(c) if c != chr(39) else chr(34) + chr(39) + chr(34)}: {k}' for c, k in harfler.items()))
        f.write('/// İç kod -> karakter (0x9ca).\nconst kodHarfleri = <int, String>{%s};\n\n'
                % ', '.join(f'{k}: {d(c)}' for k, c in kodlar.items()))
        f.write('/// Harfin klavyedeki yeri; öneri uzaklığı için (0x1568).\nconst klavyeYerleri = <int>%s;\n\n' % dizi(bayt(0x1568, 32)))
        f.write('/// Son harfi değiştiren tablo: kitab -> kitap (0x1588).\nconst sonHarfDegisimi = <int>%s;\n\n' % dizi(bayt(0x1588, 32)))
        f.write('/// Uyum sınıfı (ü, u, i, ı) -> ünlü (0x15a9).\nconst uyumUnluleri = <int>%s;\n\n' % dizi(bayt(0x15A9, 4)))
        f.write('/// Harfin ses bilgisi: 0x80 ünsüz, değilse alt 2 bit uyum sınıfı (0x15ad).\nconst sesBilgisi = <int>%s;\n\n' % dizi(bayt(0x15AD, 32)))
        f.write('/// Mecaz, Argo, Renk, Türemiş (0x15cf).\nconst grupAdlari = <String>[%s];\n\n' % ', '.join(map(d, turler)))
        f.write('/// Uzmanlık alanları (0x15d7).\nconst alanAdlari = <String>[%s];\n\n' % ', '.join(map(d, alanlar)))
        f.write('/// İngilizce karşılıklardaki kısaltmalar (0x1617).\nconst kisaltmalar = <String>[%s];\n\n' % ', '.join(map(d, kisaltmalar)))

        # Editör: karakterlerin sırası 0xea5'teki ağırlıklardan gelir.
        agirlik = coz(0xEA5, 256)
        sira = sorted((agirlik[k], k) for k in range(32, 256) if k != 0xFF)
        duzen = bytes(k for _, k in sira).decode('cp857', 'ignore')
        f.write('/// Paragraf sıralamada karakterlerin sırası (0xea5).\nconst siralamaDuzeni = %s;\n\n' % d(duzen))
        liste = coz(0x833, 224).decode('cp1254', 'replace').replace('\ufffd', ' ')
        f.write('/// Karakter Listesi: 32-255 (0x813).\nconst karakterListesi = %s;\n\n' % d(liste))
        # Heceleme: 'A'dan başlayan tür tablosu (0xd06) ve bölünme yerleri elle
        # verilmiş sözcükler (0xce9: harf sayısı, yer sayısı, iç kodlar, yerler).
        tur = coz(0xD06, 256 - 0x41)
        turler = {'ünlü': '', 'ünsüz': ''}
        for i, c in enumerate(liste[0x21:]):
            if c != ' ' and tur[i] < 2:
                turler['ünlü' if tur[i] else 'ünsüz'] += c
        f.write('/// Hecelemede ünlü ve ünsüz sayılan karakterler (0xd06); öbürleri harf değil.\n'
                'const heceUnluleri = %s;\nconst heceUnsuzleri = %s;\n\n' % (d(turler['ünlü']), d(turler['ünsüz'])))
        istisna, yer = coz(0xCE9, 64), 0
        f.write('/// Hecelemede kurala uymayan sözcükler ve bölünme yerleri (0xce9).\n'
                'const heceIstisnalari = <String, List<int>>{')
        while istisna[yer]:
            harf, kac = istisna[yer], istisna[yer + 1]
            yer += 2 + harf
            f.write('%s: %s, ' % (d(''.join(kodlar[k] for k in istisna[yer - harf:yer])),
                                  dizi([k for k in istisna[yer:yer + kac] if k])))
            yer += kac
        f.write('};\n\n')
        f.write('/// "Sıralama Ayıraç" seçenekleri (0x1059); ilki TAB.\nconst siralamaAyiraclari = <String>[%s];\n\n'
                % ', '.join(d(chr(b)) if b != 9 else "'\\t'" for b in coz(0x1059, 8)))
        ini = open(os.path.join(kaynak, 'MTU.INI'), 'rb').read()
        adlar = coz(0xFA5, 64).split(b'\0')
        f.write('/// Klavye düzenleri (MTU.INI). Katmanlar ve tuş sırası için bkz. lib/klavye/klavye.dart.\n'
                'const klavyeDuzenleri = <({String ad, List<String> katmanlar, List<String> simgeler})>[\n')
        for i in range(3):
            bas = DUZENLER + DUZEN_BOYU * i + 2 * TUS
            katman = [struct.unpack_from(f'<{TUS}H', ini, bas + 2 * TUS * k) for k in range(4)]
            f.write('  (\n    ad: %s,\n    katmanlar: [\n%s    ],\n    simgeler: [%s],\n  ),\n' % (
                d(adlar[i].decode('cp1254')),
                ''.join(f"      {d(''.join(liste[(s & 0xFF) - 32] for s in k))},\n" for k in katman),
                ', '.join(d(''.join(str(s >> 8 & 1) for s in katman[k])) for k in (0, 2))))
        f.write('];\n\n')
        bicim = coz(0x1015, 68).decode('ascii')
        f.write('/// Metindeki `<BL>`, `<IT>` gibi biçim kodları; denetim atlar (0x1015).\nconst bicimKodlari = <String>{%s};\n'
                % ', '.join(d(bicim[i:i + 2]) for i in range(0, 68, 2)))
    for ad in ('MTU.TUR', 'MTU.TES', 'MTU.ING', 'MTU.SOZ'):
        shutil.copyfile(os.path.join(kaynak, ad), os.path.join(uygulama, 'assets/veri', ad))
    print(len(harfler), 'harf,', len(kodlar), 'kod;', 'eksik temel kod:', [i for i in range(32) if i not in kodlar])
    print('kisaltmalar', kisaltmalar)
    print('harfler', harfler)


if __name__ == '__main__':
    main(*sys.argv[1:3])
