#!/usr/bin/env python3
"""Adam Asma'nın sözcük listelerini orijinal programın seçme kuralıyla çıkarır.

Kullanım: python3 araclar/oyun_sozcukleri.py orijinal uygulama/assets/veri

Kural MTU.EXE'den okundu (3. kod bölümü, 0x4b79): sözlükten rastgele bir kayıt
alınır, şunlara uymayan kayıt atılıp yenisi çekilir:
  - 5-15 harf
  - sınıf kaydında 2. baytın 7. ve 6. bitleri 0, 1. baytın 7. biti 0, 6. biti 1
    (fiil kökleri ve kitab, ağac gibi yumuşamış gövdeler böylece elenir)
Harfler oyunda kodun alt 5 bitiyle yazılır: şapka düşer (harikulâde ->
HARİKULADE), kullanıcı sözlüğündeki büyük harf işareti (0x80) yok sayılır.

MTU.TUR ve sözcük biçimi: araclar/turkce_veri_coz.py başındaki açıklama.
MTU.SOZ: 'MG2\\x1a', sözcük sayısı u16, harf havuzunun boyu u16, havuz, sözcük
x 4 bayt. Kayıtlar MTU.TUR ile aynı biçimde, iki farkla: ilk iki harf de
kaydın içindedir ve bit2 havuzu seçer (1: MTU.SOZ'un havuzu, 0: MTU.TUR'un).
"""
import os
import struct
import sys

HARFLER = 'ABCÇDEFGĞHIİJKLMNOÖPQRSŞTUÜVWXYZ'  # oyundaki 5 bitlik harf kodu
SOZCUK_SAYISI = 26775
SOZCUK_YERI = 47180
HAVUZ_YERI = SOZCUK_YERI + SOZCUK_SAYISI * 4
HAVUZ_BOYU = 62800


def govde(kayit, havuz, son_harf=None):
    """Kaydın harf kodları. [son_harf]: bit2 işaretliyse son harfi değiştiren tablo."""
    ofset, uzunluk = kayit[2] | kayit[3] << 8, kayit[1] >> 3
    if uzunluk <= 2:
        return kayit[2:2 + uzunluk]
    if uzunluk < 23:
        h = havuz[ofset:ofset + uzunluk]
        if son_harf and kayit[1] & 4:
            h = h[:-1] + bytes([son_harf[h[-1] & 31]])
        return h
    n, tur = 3 + (uzunluk - 23) // 3, (uzunluk - 23) % 3
    h = havuz[ofset:ofset + n]
    return h[-1:] + h[:-1] if tur == 0 else h[1:] + h[:1] if tur == 1 else h[::-1]


def oyuna_uygun(kayit, harfler, siniflar):
    no = (kayit[0] | kayit[1] << 8) & 0x3FF
    s = siniflar[4 * no:4 * no + 4]
    return 5 <= len(harfler) <= 15 and not s[2] & 0xC0 and s[1] & 0xC0 == 0x40


def yaz(yol, sozcukler):
    sirali = sorted(set(sozcukler))
    with open(yol, 'w', encoding='utf-8') as f:
        f.writelines(''.join(HARFLER[k & 31] for k in s) + '\n' for s in sirali)
    print(os.path.basename(yol), len(sirali), 'sözcük')


def main(kaynak, hedef):
    oku = lambda ad: open(os.path.join(kaynak, ad), 'rb').read()
    tur, soz, exe = oku('MTU.TUR'), oku('MTU.SOZ'), oku('MTU.EXE')
    son_harf = exe[0x1b388:0x1b388 + 32]
    havuz = tur[HAVUZ_YERI:HAVUZ_YERI + HAVUZ_BOYU]
    siniflar = tur[HAVUZ_YERI + HAVUZ_BOYU:]
    dizin = struct.unpack_from('<1025H', tur, 78)

    ana = []
    for ilk_iki in range(1024):
        for i in range(dizin[ilk_iki], dizin[ilk_iki + 1]):
            kayit = tur[SOZCUK_YERI + 4 * i:SOZCUK_YERI + 4 * i + 4]
            harfler = bytes([ilk_iki >> 5, ilk_iki & 31]) + govde(kayit, havuz, son_harf)
            if oyuna_uygun(kayit, harfler, siniflar):
                ana.append(bytes(h & 31 for h in harfler))
    yaz(os.path.join(hedef, 'oyun-ana.txt'), ana)

    assert soz[:4] == b'MG2\x1a'
    sayi, boy = struct.unpack_from('<HH', soz, 4)
    assert len(soz) == 8 + boy + 4 * sayi
    kullanici = []
    for i in range(sayi):
        kayit = soz[8 + boy + 4 * i:][:4]
        harfler = govde(kayit, soz[8:8 + boy] if kayit[1] & 4 else havuz)
        if oyuna_uygun(kayit, harfler, siniflar):
            kullanici.append(bytes(h & 31 for h in harfler))
    yaz(os.path.join(hedef, 'oyun-kullanici.txt'), kullanici)


if __name__ == '__main__':
    main(*sys.argv[1:3])
