#!/usr/bin/env python3
"""Uygulamanın kullandığı resimleri cikti/bitmap'ten hazırlar.

Kullanım: python3 araclar/resim_hazirla.py cikti/bitmap uygulama/assets/bitmap

Çoğu resim aynen kopyalanır. İki şey orijinal programın çizim kuralıyla üretilir:

Ölçekli resimler: program 7400 ve 7401'i pencereye göre daraltıp genişletir.
Windows bunu sütun/satır atarak ya da yineleyerek yapar; hangilerinin kaldığı
orijinal ekranla karşılaştırılarak bulundu (kayma değerleri en az hatalı olan).
7401'in 98 -> 100 büyütmesinde yinelenen ve Hakkında'daki 98 -> 70x65
küçültmesinde atılan satır ve sütunların yeri kesin değil (16 renkli emülatör
satırları atmak yerine üst üste bindiriyor).

Soluk düğmeler: düğme resminin siyah ve koyu renkli noktalarının satranç
deseninde yarısı siyah çizilir, geri kalan her yer zemin rengidir. Orijinalde
Sözlük, Başla ve harf düğmelerinde piksel piksel aynısı görüldü.

Program simgesi: orijinal 32x32 ikon tam sayı katlarında büyütülüp uygulamanın
macOS ve Windows simgelerine yazılır.
"""
import os
import shutil
import sys

from PIL import Image

KOPYA = (
    [t + n for n in range(200, 206) for t in (1000, 3000, 5000)]
    + [t + n for n in (2, 501, *range(503, 518)) for t in (1000, 3000, 5000)]
    + [t + n for n in range(800, 830) for t in (1000, 3000)]
    + [498, 499, 7200, 7201, 7300, 7301, 7401] + list(range(7600, 7610))
)
# ad: (kaynak, en, boy, x kayması, y kayması)
OLCEKLI = {
    '7400_ana': (7400, 220, 98, 66, 0),
    '7400_oyun': (7400, 240, 80, 200, 43),
    '7401_oyun': (7401, 100, 100, 50, 50),
    '7401_hakkinda': (7401, 70, 65, 42, 31),
}
# Harf düğmelerinin mavi yazısı soluklaşınca kaybolur, hepsi aynı görünür.
SOLUK = {'soluk_harf': 1800, **{f'soluk_{n}': n + 1000 for n in (505, 508, 509, 511, 515, 516, 517)}}
KOYU = {(0, 0, 0), (128, 128, 128), (128, 0, 0), (0, 128, 0), (0, 0, 128),
        (128, 128, 0), (128, 0, 128), (0, 128, 128)}


def olcekle(resim, en, boy, kx, ky):
    o = Image.new('RGB', (en, boy))
    for y in range(boy):
        for x in range(en):
            o.putpixel((x, y), resim.getpixel(((x * resim.width + kx) // en, (y * resim.height + ky) // boy)))
    return o


def soluklastir(resim):
    o = Image.new('RGBA', resim.size, (0, 0, 0, 0))
    for y in range(resim.height):
        for x in range(resim.width):
            if (x + y) & 1 and resim.getpixel((x, y)) in KOYU:
                o.putpixel((x, y), (0, 0, 0, 255))
    return o


def simge_yaz(ikon, uygulama):
    boy = lambda n: ikon.resize((n, n), Image.NEAREST if n >= ikon.width else Image.BOX)
    mac = os.path.join(uygulama, 'macos/Runner/Assets.xcassets/AppIcon.appiconset')
    for n in (16, 32, 64, 128, 256, 512, 1024):
        boy(n).save(os.path.join(mac, f'app_icon_{n}.png'))
    boyler = [boy(n) for n in (256, 128, 96, 64, 32, 16)]
    boyler[0].save(os.path.join(uygulama, 'windows/runner/resources/app_icon.ico'),
                   sizes=[b.size for b in boyler], append_images=boyler[1:])


def main(kaynak, hedef):
    ac = lambda no: Image.open(os.path.join(kaynak, f'{no}.png')).convert('RGB')
    kaydet = lambda resim, ad: resim.save(os.path.join(hedef, f'{ad}.png'))
    for no in KOPYA:
        shutil.copyfile(os.path.join(kaynak, f'{no}.png'), os.path.join(hedef, f'{no}.png'))
    shutil.copyfile(os.path.join(kaynak, '../ikon/1.png'), os.path.join(hedef, 'ikon.png'))
    simge_yaz(Image.open(os.path.join(kaynak, '../ikon/1.png')).convert('RGBA'), os.path.join(hedef, '../..'))
    for ad, (no, *olcu) in OLCEKLI.items():
        kaydet(olcekle(ac(no), *olcu), ad)
    for ad, no in SOLUK.items():
        kaydet(soluklastir(ac(no)), ad)
    print(len(KOPYA) + 1 + len(OLCEKLI) + len(SOLUK), 'resim')


if __name__ == '__main__':
    main(*sys.argv[1:3])
