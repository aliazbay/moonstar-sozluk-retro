/// "MoonStar Hakkında" penceresi, DLG 2220. Yazılar MTU.EXE'de şifreli duruyor;
/// oradan çözülerek aynen alındı. Satırların bölündüğü yerler
/// referans/windows98/hakkinda.png'den.
library;

import 'package:flutter/widgets.dart';

import '../arayuz/pencere_dugmesi.dart';
import '../arayuz/ses.dart';
import '../arayuz/uc_boyutlu_cerceve.dart';
import '../arayuz/win31.dart';
import '../arayuz/yazili_dugme.dart';
import 'pencere_yonetimi.dart';

const hakkindaBoyutu = Size(305, 338);

const double _k = 1.0 * goruntuKatsayisi;

/// Kaynakta kendi yazı tipi (Helv 8) olan tek pencere bu; o yüzden 1 DLU
/// burada 2 değil 1,75 x 1,625 piksel. Windows her sayıyı ayrı yuvarlar.
double _x(num dlu) => (dlu * 1.75).roundToDouble();
double _y(num dlu) => (dlu * 1.625).roundToDouble();

/// Helv 8 kalın yerine Arial; boyutu orijinal satır genişliklerinden ölçüldü.
const _yaziStili = TextStyle(
  color: renkYazi,
  fontSize: 11.8 * _k,
  height: 13 / 11.8,
  letterSpacing: 0,
  fontWeight: FontWeight.bold,
  fontFamily: 'Arial',
  fontFamilyFallback: ['Helvetica'],
);
const _satir = StrutStyle(
  fontSize: 11.8 * _k,
  height: 13 / 11.8,
  fontWeight: FontWeight.bold,
  fontFamily: 'Arial',
  fontFamilyFallback: ['Helvetica'],
  forceStrutHeight: true,
);

/// Yazılar ve kaynaktaki yerleri (DLU).
const _yazilar = [
  (50, 8, 'MoonStar Türkçe Dil Kılavuzu'),
  // Aslı "... MoonStar A.Ş."; sonu kutuya sığmadığı için orijinalde de görünmüyor.
  (50, 18, 'CopyRight © 1994-1995 MoonStar'),
  (50, 28, 'Tel'),
  (65, 28, ': (0212) 230 21 95 - 231 96 24'),
  (50, 38, 'Fax'),
  (65, 38, ': (0212) 231 59 34'),
  (51, 54, 'İHLAS Bilgi İşlem ve Ticaret A.Ş.'),
  (51, 66, 'Tel'),
  (66, 66, ': (0212) 552 45 41'),
  (51, 76, 'Fax'),
  (66, 76, ': (0212) 652 87 45'),
  (69, 106, 'D İ K K A T'),
  (
    8,
    116,
    'Bu ürün MoonStar A.Ş. tarafından üretilmiş olup,\n'
        "sadece İHLAS A.Ş.'nin pazarladığı bilgisayarlar\n"
        'üzerinde profesyonel olmayan amaçlar için\n'
        'kullanılabilir.',
  ),
  (
    8,
    152,
    'Aksi 5846 sayılı Fikir ve Sanat Eserleri kanunu\n'
        'göre suç teşkil edecektir.',
  ),
];

class HakkindaPenceresi extends StatefulWidget {
  const HakkindaPenceresi({super.key});

  @override
  State<HakkindaPenceresi> createState() => _HakkindaPenceresiState();
}

class _HakkindaPenceresiState extends State<HakkindaPenceresi> {
  @override
  void initState() {
    super.initState();
    // Orijinalde pencere açılırken MT2 çalar.
    sesCal(2);
  }

  Widget _konum(double x, double y, double en, double boy, Widget child) =>
      Positioned(left: x * _k, top: y * _k, width: en * _k, height: boy * _k, child: child);

  Widget _cerceve(num x, num y, num en, num boy) => _konum(
    _x(x),
    _y(y),
    _x(en),
    _y(boy),
    UcBoyutluCerceve(baslik: '', genislik: _x(en) * _k, yukseklik: _y(boy) * _k),
  );

  Widget _resim(String ad) => Image.asset('assets/bitmap/$ad.png', fit: BoxFit.fill, filterQuality: FilterQuality.none);

  @override
  Widget build(BuildContext context) {
    return EnterEscKapatir(
      child: SizedBox(
        width: hakkindaBoyutu.width * _k,
        height: hakkindaBoyutu.height * _k,
        child: Stack(
          children: [
            _cerceve(15, 6, 24, 36),
            _cerceve(4, 90, 166, 83),
            _konum(_x(18), _y(20), 32, 32, _resim('ikon')),
            _konum(_x(6), _y(54), 70, 65, _resim('7401_hakkinda')),
            for (final (x, y, yazi) in _yazilar)
              Positioned(
                left: _x(x) * _k,
                top: _y(y) * _k,
                child: Text(yazi, style: _yaziStili, strutStyle: _satir, softWrap: false),
              ),
            _konum(
              _x(71),
              _y(178),
              65,
              41,
              DecoratedBox(
                decoration: BoxDecoration(border: Border.fromBorderSide(win31Cizgi(renkKaraKenar))),
                child: Padding(
                  padding: const EdgeInsets.all(_k),
                  child: PencereDugmesi(
                    key: const Key('dugme501'),
                    kaynakNo: 501,
                    olcek: goruntuKatsayisi,
                    ilkOdak: true,
                    onBasildi: () => pencereKapat(context),
                  ),
                ),
              ),
            ),
            // Orijinalde yok. Orijinal öğelerin yerini değiştirmeden, çerçevenin
            // sağ kenarına hizalı ve Tamam ile aynı boyda.
            _konum(
              213,
              290,
              85,
              39,
              YaziliDugme(
                key: const Key('buSurum'),
                yazi: 'Bu Sürüm\nHakkında',
                stil: _yaziStili,
                onBasildi: () => pencereAc(context, Pencere.buSurum),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
