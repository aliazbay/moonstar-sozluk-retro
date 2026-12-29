/// "MoonStar Türkçe Dil Kılavuzu" ana penceresi. Altı düğmeli yerleşim
/// cikti/arayuz.txt'de yok; koordinatlar referans/ana-pencere.jpg üzerinde
/// orijinal resimler eşleştirilerek bulundu (orijinal piksel, pencere içi).
library;

import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../arayuz/pencere_dugmesi.dart';
import '../arayuz/uc_boyutlu_cerceve.dart';
import '../arayuz/win31.dart';
import '../arayuz/yazili_dugme.dart';
import '../denetim/veri_klasoru.dart';
import 'pencere_yonetimi.dart';

const anaPencereBoyutu = Size(350, 247);

/// "Bu Sürüm Hakkında" düğmesinin pencerenin üstüne eklediği yer. Yerel kod
/// pencereyi baştan bu boyda açar.
const _seritBoyu = 32.0;

/// Düğmeye basıldığını sonraki açılışlara bildiren dosya.
const _basildiDosyasi = 'bu-surum-goruldu';

/// Testler değiştirir.
VeriKlasoru anaPencereKlasoru = VeriKlasoru.varsayilan();

class AnaPencere extends StatefulWidget {
  const AnaPencere({super.key});

  @override
  State<AnaPencere> createState() => _AnaPencereState();
}

class _AnaPencereState extends State<AnaPencere> {
  /// Orijinalde olmayan şerit. Düğmesine bir kez basılıp açtığı pencere
  /// kapanınca kalkar, ana pencere orijinal ölçüsüne döner.
  double _serit = 0;
  bool _buSurumAcik = false;

  @override
  void initState() {
    super.initState();
    _seridiKur();
    // Yerel menüden istenen pencereler (macos/Runner/AppDelegate.swift).
    pencereKanali.setMethodCallHandler((cagri) async {
      if (cagri.method == 'menudenAc' && mounted) {
        await pencereAc(context, Pencere.parametreden([cagri.arguments as String]));
      }
    });
  }

  @override
  void dispose() {
    pencereKanali.setMethodCallHandler(null);
    super.dispose();
  }

  Future<void> _seridiKur() async {
    if (await anaPencereKlasoru.oku(_basildiDosyasi) == null && mounted) _seritYap(_seritBoyu);
  }

  void _seritYap(double boy) {
    setState(() => _serit = boy);
    pencereBoyutu(Size(anaPencereBoyutu.width, anaPencereBoyutu.height + boy));
  }

  Future<void> _buSurumAc() async {
    if (_buSurumAcik) return;
    _buSurumAcik = true;
    final kapanis = pencereAc(context, Pencere.buSurum, bekle: true);
    try {
      await anaPencereKlasoru.yaz(_basildiDosyasi, '');
    } on FileSystemException {
      // Yazılamazsa düğme bir sonraki açılışta yine görünür.
    }
    await kapanis;
    _buSurumAcik = false;
    if (mounted) _seritYap(0);
  }

  /// [y], orijinal pencerenin üst kenarından.
  Widget _konum(double x, double y, double en, double boy, Widget child) {
    const k = goruntuKatsayisi;
    return Positioned(left: x * k, top: (y + _serit) * k, width: en * k, height: boy * k, child: child);
  }

  Widget _dugme(
    BuildContext context,
    int kaynakNo,
    double x,
    double y, {
    required Pencere acilan,
    bool ilkOdak = false,
  }) {
    return _konum(
      x,
      y,
      104,
      50,
      PencereDugmesi(
        key: Key('dugme$kaynakNo'),
        kaynakNo: kaynakNo,
        olcek: goruntuKatsayisi,
        ilkOdak: ilkOdak,
        onBasildi: () => pencereAc(context, acilan),
      ),
    );
  }

  Widget _resim(String ad) => IgnorePointer(
    child: Image.asset('assets/bitmap/$ad.png', fit: BoxFit.fill, filterQuality: FilterQuality.none),
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: anaPencereBoyutu.width * goruntuKatsayisi,
      height: (anaPencereBoyutu.height + _serit) * goruntuKatsayisi,
      child: Stack(
        children: [
          // Orijinalde düğmelerin dışında her yere (resimler, çerçeveler, kenar
          // boşlukları) basmak Hakkında penceresini açar.
          Positioned.fill(
            child: Listener(
              key: const Key('hakkindaAlani'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: (olay) {
                if (olay.buttons == kPrimaryButton) pencereAc(context, Pencere.hakkinda);
              },
            ),
          ),
          if (_serit > 0)
            _konum(
              10,
              10 - _serit,
              330,
              22,
              YaziliDugme(
                key: const Key('buSurum'),
                yazi: 'Bu Sürüm Hakkında',
                stil: win31YaziStili,
                onBasildi: _buSurumAc,
              ),
            ),
          _konum(10, 10, 330, 113, const IgnorePointer(child: CokukCerceve())),
          _konum(10, 130, 330, 108, const IgnorePointer(child: CokukCerceve())),
          _dugme(context, 200, 15, 15, acilan: Pencere.denetim, ilkOdak: true), // Türkçe Denetim
          _dugme(context, 201, 123, 15, acilan: Pencere.turkceIngilizce), // Türkçe / İngilizce
          _dugme(context, 202, 231, 15, acilan: Pencere.esAnlamlilar), // Türkçe Eş Anlamlılar
          _dugme(context, 203, 15, 69, acilan: Pencere.klavye), // Klavye
          _dugme(context, 204, 123, 69, acilan: Pencere.ingilizceTurkce), // İngilizce / Türkçe
          _dugme(context, 205, 231, 69, acilan: Pencere.adamAsma), // Adam Asma
          _konum(14, 135, 98, 98, _resim('7401')),
          _konum(116, 135, 220, 98, _resim('7400_ana')),
        ],
      ),
    );
  }
}
