#!/usr/bin/env python3
"""MTU.HLP (Windows 3.x yardım dosyası) içindeki metni çıkarır.

Kullanım: python3 araclar/yardim_coz.py orijinal/MTU.HLP cikti/yardim.txt

Dosya Windows 3.0 biçiminde (sürüm 3.15): bloklar LZ77'siz, kayıtlar göreli
adresli, konu metni kayıt tipi 1. 3.1 dosyaları (sürüm 3.21) desteklenmez.

Biçim: başlık + iç dizin (B+ ağacı) + iç dosyalar. |SYSTEM sürüm ve sıkıştırma
bilgisini, |Phrases ortak sözcük parçalarını, |TOPIC konu metnini tutar.
Metindeki 1-15 arası baytlar parça numarasıdır.
"""
import re
import struct
import sys

u16 = lambda b, p: struct.unpack_from('<H', b, p)[0]
s16 = lambda b, p: struct.unpack_from('<h', b, p)[0]
s32 = lambda b, p: struct.unpack_from('<i', b, p)[0]


def ic_dosyalar(d):
    assert s32(d, 0) == 0x00035F3F, 'Windows yardım dosyası değil'
    kok = s32(d, 4) + 9
    sayfa_boyu, ilk = u16(d, kok + 4), kok + 38
    sayfa, duzey = s16(d, kok + 26), s16(d, kok + 32)
    for _ in range(duzey - 1):
        sayfa = s16(d, ilk + sayfa * sayfa_boyu + 4)
    sonuc = {}
    while sayfa != -1:
        t = ilk + sayfa * sayfa_boyu
        p = t + 8
        for _ in range(s16(d, t + 2)):
            son = d.index(0, p)
            ad = d[p:son].decode('latin-1')
            yer = s32(d, son + 1)
            p = son + 5
            sonuc[ad] = d[yer + 9:yer + 9 + s32(d, yer + 4)]
        sayfa = s16(d, t + 6)
    return sonuc


def parcalar(d):
    n = u16(d, 0)
    ofset = [u16(d, 4 + 2 * i) for i in range(n + 1)]
    return [d[4 + ofset[i]:4 + ofset[i + 1]] for i in range(n)]


def parca_ac(veri, parca):
    cikis = bytearray()
    p = 0
    while p < len(veri):
        b = veri[p]
        p += 1
        if 0 < b < 16:
            k = 256 * (b - 1) + veri[p]
            p += 1
            cikis += parca[k // 2]
            if k & 1:
                cikis.append(32)
        else:
            cikis.append(b)
    return bytes(cikis)


def coz(b):
    # Parça tablosu ve "A.Ş.'ye" sözü Türkçe harfleri Windows-1254 dışında bir
    # kodla yazar; orijinal yardım penceresinde bu harfler bozuk görünür.
    return b.translate(bytes.maketrans(b'\x9a\x9b\x9c\x9d\x9f', b'\xdd\xfd\xde\xfe\xf0')).decode('cp1254')


class Okur:
    def __init__(self, b):
        self.b, self.p = b, 0

    def kisa(self):
        self.p += 2 if self.b[self.p] & 1 else 1

    def uzun(self):
        self.p += 4 if self.b[self.p] & 1 else 2

    def sayi(self):
        if self.b[self.p] & 1:
            v = (u16(self.b, self.p) >> 1) - 0x4000
            self.p += 2
        else:
            v = (self.b[self.p] >> 1) - 0x40
            self.p += 1
        return v


def paragraf(bicim, metin):
    """Biçim komutlarını izleyip metni düz yazıya çevirir (kayıt tipi 1)."""
    o = Okur(bicim)
    o.uzun()
    o.p += 4
    bayrak = u16(bicim, o.p)
    o.p += 2
    if bayrak & 1:
        o.uzun()
    for bit in (2, 4, 8, 0x10, 0x20, 0x40):
        if bayrak & bit:
            o.sayi()
    if bayrak & 0x100:
        o.p += 3
    if bayrak & 0x200:
        for _ in range(o.sayi()):
            v = u16(bicim, o.p) >> 1 if bicim[o.p] & 1 else bicim[o.p] >> 1
            o.kisa()
            if v & 0x4000:
                o.kisa()
    satirlar = metin.split(b'\0')
    cikis = []
    for s in satirlar:
        cikis.append(coz(s))
        if o.p >= len(bicim):
            continue
        k = bicim[o.p]
        if k == 0xFF:
            o.p = len(bicim)
        elif k in (0x81, 0x82):
            cikis.append('\n')
            o.p += 1
        elif k == 0x83:
            cikis.append('\t')
            o.p += 1
        elif k == 0x80:
            o.p += 3
        elif k == 0x89:
            o.p += 1
        elif k == 0x8B:
            cikis.append(' ')
            o.p += 1
        elif k == 0x8C:
            cikis.append('-')
            o.p += 1
        elif k in (0x86, 0x87, 0x88):
            cikis.append('[resim]')
            o.p += 2
            o2 = o.b[o.p]
            boy = Okur(bicim[o.p:])
            v = (s32(bicim, o.p) >> 1) - 0x40000000 if o2 & 1 else (u16(bicim, o.p) >> 1) - 0x4000
            boy.uzun()
            o.p += boy.p + v
        elif k == 0x20:
            o.p += 5
        elif k == 0x21:
            o.p += 3
        elif k in (0xC8, 0xCC, 0xEA, 0xEB, 0xEE, 0xEF):
            o.p += 3 + u16(bicim, o.p + 1)
        elif 0xE0 <= k <= 0xE7:
            o.p += 5
        else:
            cikis.append(f'[bilinmeyen komut {k:02X}]')
            o.p = len(bicim)
    return ''.join(cikis)


def kayitlar(konu, parca):
    """Kayıtları gezer. 2048 baytlık her bloğun başındaki 12 bayt atlanır."""
    def oku(yer, n):
        sonuc = b''
        while len(sonuc) < n and yer < len(konu):
            if yer % 2048 < 12:
                yer += 12 - yer % 2048
            son = min(yer + n - len(sonuc), (yer // 2048 + 1) * 2048)
            sonuc += konu[yer:son]
            yer = son
        return sonuc

    yer = 12
    while yer < len(konu):
        blok, uzun2, _, sonraki, uzun1 = struct.unpack('<5i', oku(yer, 20))
        ham = oku(yer, blok)
        yield ham[20], ham[21:uzun1], parca_ac(ham[uzun1:], parca)[:uzun2]
        if sonraki <= 0:
            break
        yer += sonraki


def main(girdi, cikti):
    dosya = ic_dosyalar(open(girdi, 'rb').read())
    minor = u16(dosya['|SYSTEM'], 2)
    assert minor == 15, f'beklenmeyen sürüm 3.{minor}'
    satir, konu = [], 0
    for tip, bir, iki in kayitlar(dosya['|TOPIC'], parcalar(dosya['|Phrases'])):
        if tip == 2:
            if not iki.strip(b'\0'):
                continue  # son kayıt: boş başlık
            konu += 1
            satir.append('\n=== ' + coz(iki.split(b'\0')[0]) + '\n')
        elif tip == 1:
            satir.append(paragraf(bir, iki))
        else:
            satir.append(f'[çözülmeyen kayıt tipi {tip:02X}]')
    metin = re.sub(r'\n{3,}', '\n\n', ''.join(satir)).strip() + '\n'
    with open(cikti, 'w', encoding='utf-8') as f:
        f.write(metin)
    print(f'{konu} konu, {len(metin)} harf')


if __name__ == '__main__':
    main(*sys.argv[1:3])
