/// Klavye düğmesinin açtığı pencereler. Orijinalde her biri bir öncekini
/// bekletir: Klavye Seçimi, tuşlar (Edit), Karakter Listesi.
library;

import 'package:flutter/widgets.dart';

import '../arayuz/win31.dart';
import '../denetim/pencereler/karakter_listesi.dart';
import '../klavye/klavye_pencereleri.dart';
import 'pencere_yonetimi.dart';

/// Tuşlar penceresiyle Karakter Listesi arasında gidip gelen karakter kodu.
const _karakter = 'karakter';

/// Üstünde açtığı pencere kapanana kadar tıklanamaz.
mixin _Bekleyen<T extends StatefulWidget> on State<T> {
  bool _bekliyor = false;

  Future<void> bekleyerekAc(Pencere pencere, {String? baslik}) async {
    setState(() => _bekliyor = true);
    await pencereAc(context, pencere, baslik: baslik, bekle: true);
    if (mounted) setState(() => _bekliyor = false);
  }

  Widget kutu(Size boyut, Widget icerik) => SizedBox.fromSize(
    size: boyut * (1.0 * goruntuKatsayisi),
    child: EscKapatir(
      child: AbsorbPointer(absorbing: _bekliyor, child: icerik),
    ),
  );
}

class KlavyeSecimiPenceresi extends StatefulWidget {
  const KlavyeSecimiPenceresi({super.key});

  @override
  State<KlavyeSecimiPenceresi> createState() => _KlavyeSecimiPenceresiState();
}

class _KlavyeSecimiPenceresiState extends State<KlavyeSecimiPenceresi> with _Bekleyen {
  @override
  Widget build(BuildContext context) => kutu(
    klavyeSecimiBoyutu,
    KlavyeSecimi(
      kapat: () => pencereKapat(context),
      tuslariAc: (baslik) => bekleyerekAc(Pencere.klavyeTuslari, baslik: baslik),
    ),
  );
}

class KlavyeTuslariPenceresi extends StatefulWidget {
  const KlavyeTuslariPenceresi({super.key});

  @override
  State<KlavyeTuslariPenceresi> createState() => _KlavyeTuslariPenceresiState();
}

class _KlavyeTuslariPenceresiState extends State<KlavyeTuslariPenceresi> with _Bekleyen {
  Future<int> _karakterSor(int kod) async {
    await sakla(_karakter, kod);
    await bekleyerekAc(Pencere.karakterListesi);
    return await saklananiOku(_karakter) ?? kod;
  }

  @override
  Widget build(BuildContext context) =>
      kutu(klavyeTuslariBoyutu, KlavyeTuslari(kapat: () => pencereKapat(context), karakterSor: _karakterSor));
}

class KarakterListesiPenceresi extends StatefulWidget {
  const KarakterListesiPenceresi({super.key});

  @override
  State<KarakterListesiPenceresi> createState() => _KarakterListesiPenceresiState();
}

class _KarakterListesiPenceresiState extends State<KarakterListesiPenceresi> {
  final _ilkKod = saklananiOku(_karakter);

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: karakterListesiBoyutu * (1.0 * goruntuKatsayisi),
    child: EnterEscKapatir(
      child: FutureBuilder(
        future: _ilkKod,
        builder: (context, kod) => kod.connectionState != ConnectionState.done
            ? const SizedBox.expand()
            : KarakterListesi(
                ilkKod: kod.data ?? 32,
                degisti: (k) => sakla(_karakter, k),
                kapat: () => pencereKapat(context),
              ),
      ),
    ),
  );
}
