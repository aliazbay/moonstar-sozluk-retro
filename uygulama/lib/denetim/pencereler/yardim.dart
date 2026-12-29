/// Yardım > İçerik: MTU.HLP'nin metni (cikti/yardim.txt, araclar/yardim_coz.py).
/// Orijinalde Windows'un yardım programı açıyordu; bu onun yalın karşılığı
/// (referans/windows98/yardim-icerik.png).
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../arayuz/win31.dart';
import '../../arayuz/win31_iletisim.dart';
import '../../arayuz/win31_kaydirma_cubugu.dart';
import '../../arayuz/yazili_dugme.dart';
import '../../dil/metin_islemleri.dart';

const _boyut = Size(440, 340);
const double _k = 1.0 * goruntuKatsayisi;
const double _dugmeBoyu = 24;

const _yazi = TextStyle(color: renkYazi, fontFamily: 'Arial', fontSize: 13 * _k, height: 1.25);
final _baslik = _yazi.copyWith(fontWeight: FontWeight.bold);
final _bag = _yazi.copyWith(
  color: const Color(0xFF008000),
  decoration: TextDecoration.underline,
  decorationColor: const Color(0xFF008000),
);

typedef YardimSayfasi = ({String ad, List<String> satirlar});

List<YardimSayfasi> yardimSayfalari(String metin) => [
  for (final sayfa in metin.split(RegExp('^=== ', multiLine: true)).skip(1))
    (ad: sayfa.split('\n').first.trim(), satirlar: sayfa.trimRight().split('\n').skip(1).toList()),
];

/// Sekmeyle başlayan satır bir sayfaya bağdır. Editör sayfasındaki "Dosya",
/// "Bul" gibi menü adları o menünün sayfasına gider.
int? yardimBagi(List<YardimSayfasi> sayfalar, int sayfa, String satir) {
  final ad = kucukHarf(satir.trim()).replaceAll(' -> ', ' ');
  int? bul(bool Function(String) uygun) {
    final yer = sayfalar.indexWhere((s) => uygun(kucukHarf(s.ad)));
    return yer < 0 ? null : yer;
  }

  final menuler = sayfalar[sayfa].ad == 'Türkçe Denetim Editörü';
  return (menuler ? bul((s) => s.startsWith('$ad ') && s.endsWith('menüsü')) : null) ??
      bul((s) => s == ad) ??
      bul((s) => ad.startsWith(s)) ??
      bul((s) => s.contains(ad));
}

Future<void> yardimAc(BuildContext context) async {
  final sayfalar = yardimSayfalari(await rootBundle.loadString('assets/veri/yardim.txt'));
  if (!context.mounted) return;
  await win31IletisimAc<void>(
    context,
    baslik: 'Yardım - MTU.HLP',
    icBoyut: _boyut,
    konum: const Offset(80, 10),
    icerik: (_) => _Yardim(sayfalar),
  );
}

class _Yardim extends StatefulWidget {
  const _Yardim(this.sayfalar);

  final List<YardimSayfasi> sayfalar;

  @override
  State<_Yardim> createState() => _YardimState();
}

class _YardimState extends State<_Yardim> {
  final _gecmis = [0];
  var _kaydirma = ScrollController();
  double _icerik = 0;

  @override
  void dispose() {
    _kaydirma.dispose();
    super.dispose();
  }

  void _git(VoidCallback degistir) => setState(() {
    degistir();
    _kaydirma.dispose();
    _kaydirma = ScrollController();
    _icerik = 0;
  });

  Widget _satir(int sayfa, int i, String satir) {
    if (satir.isEmpty) return const SizedBox(height: 7 * _k);
    if (!satir.startsWith('\t')) {
      // İndekste bölüm adları, ötekilerde yalnız ilk satır başlıktır.
      return Text(satir, style: sayfa == 0 || i == 0 ? _baslik : _yazi);
    }
    final hedef = yardimBagi(widget.sayfalar, sayfa, satir);
    return Padding(
      padding: const EdgeInsets.only(left: 47 * _k),
      child: Align(
        alignment: Alignment.centerLeft,
        child: hedef == null
            ? Text(satir.trim(), style: _yazi)
            : MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => _git(() => _gecmis.add(hedef)),
                  child: Text(satir.trim(), style: _bag),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sayfa = _gecmis.last;
    final gorunur = (_boyut.height - _dugmeBoyu) * _k;
    return Column(
      children: [
        SizedBox(
          height: _dugmeBoyu * _k,
          child: Row(
            children: [
              SizedBox(
                width: 60 * _k,
                child: YaziliDugme(
                  yazi: 'İçerik',
                  stil: _yazi,
                  onBasildi: () => _git(
                    () => _gecmis
                      ..clear()
                      ..add(0),
                  ),
                ),
              ),
              SizedBox(
                width: 60 * _k,
                child: YaziliDugme(
                  yazi: 'Geri',
                  stil: _gecmis.length > 1 ? _yazi : _yazi.copyWith(color: renkKoyuKenar),
                  onBasildi: () {
                    if (_gecmis.length > 1) _git(_gecmis.removeLast);
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: renkListeZemin,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: NotificationListener<ScrollMetricsNotification>(
                    onNotification: (bildirim) {
                      final icerik = bildirim.metrics.maxScrollExtent + bildirim.metrics.viewportDimension;
                      if (icerik != _icerik) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) setState(() => _icerik = icerik);
                        });
                      }
                      return false;
                    },
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                      child: ListView(
                        key: ValueKey(_gecmis.length * 1000 + sayfa),
                        controller: _kaydirma,
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(10 * _k, 10 * _k, 10 * _k, 10 * _k),
                        children: [
                          for (final (i, satir) in widget.sayfalar[sayfa].satirlar.indexed) _satir(sayfa, i, satir),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_icerik > gorunur)
                  Win31KaydirmaCubugu(
                    kontrolcu: _kaydirma,
                    icerikYuksekligi: _icerik,
                    gorunurYukseklik: gorunur,
                    satirYuksekligi: 16 * _k,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
