/// Orijinalde her pencere ayrı bir Windows penceresi. Burada da öyle: yeni
/// pencereyi yerel kod (macos/Runner/MainFlutterWindow.swift,
/// windows/runner/pencere_yoneticisi.cpp) açar ve içinde bu uygulamayı `main`
/// parametresi olarak pencerenin adıyla başlatır. Yerel kodu olmayan
/// platformda pencere aynı pencerenin içinde açılır.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../arayuz/win31.dart';
import '../denetim/pencereler/karakter_listesi.dart';
import '../klavye/klavye_pencereleri.dart';
import 'adam_asma_penceresi.dart';
import 'ana_pencere.dart';
import 'bu_surum_penceresi.dart';
import 'denetim_editoru.dart';
import 'es_anlamlilar_penceresi.dart';
import 'hakkinda_penceresi.dart';
import 'ingilizce_turkce_penceresi.dart';
import 'klavye_penceresi.dart';
import 'turkce_ingilizce_penceresi.dart';

const pencereKanali = MethodChannel('moonstar/pencere');

enum Pencere {
  // Orijinal başlık "MoonStar Türkçe Dil Kılavuzu"; "Retro" bu sürümün eki.
  ana('ana', 'MoonStar Türkçe Dil Kılavuzu Retro', anaPencereBoyutu),
  ingilizceTurkce('ingilizce-turkce', 'İngilizce Türkçe Sözlük', ingilizceTurkceBoyutu),
  turkceIngilizce('turkce-ingilizce', 'Türkçe İngilizce Sözlük', turkceIngilizceBoyutu),
  esAnlamlilar('es-anlamlilar', 'Türkçe Eş Anlamlı Sözcükler', esAnlamlilarBoyutu),
  // Boyutlandırılabilir; 640x480 ekranda tam ekran açılıyordu.
  denetim('turkce-denetim', 'MoonStar Türkçe Denetim Editörü - [isimsiz]', Size(640, 440)),
  klavye('klavye', 'Klavye Seçimi', klavyeSecimiBoyutu),
  // Başlığı gösterdiği klavyenin adı.
  klavyeTuslari('klavye-tuslari', 'Klavye', klavyeTuslariBoyutu),
  karakterListesi('karakter-listesi', 'Karakter Listesi', karakterListesiBoyutu),
  adamAsma('adam-asma', 'Kelime Oyunu', adamAsmaBoyutu),
  hakkinda('hakkinda', 'MoonStar Hakkında', hakkindaBoyutu),
  buSurum('bu-surum', 'Bu Sürüm Hakkında', buSurumBoyutu);

  const Pencere(this.ad, this.baslik, this.boyut);

  final String ad;
  final String baslik;

  /// İçerik boyutu, orijinal piksel.
  final Size boyut;

  /// `main` parametrelerinden açılacak pencere. macOS kendi parametrelerini de
  /// ekleyebildiği için tanınmayanlar yok sayılır.
  static Pencere parametreden(List<String> parametreler) =>
      values.firstWhere((p) => parametreler.contains(p.ad), orElse: () => ana);

  /// Kullanıcının en çok ne kadar küçültebileceği; null ise boyutu değişmez.
  Size? get enKucuk => this == denetim ? const Size(360, 120) : null;

  /// Zemininde duran içerik.
  Widget govde() => enKucuk == null ? PencereZemini(child: olustur()) : Material(color: renkZemin, child: olustur());

  Widget olustur() => switch (this) {
    ana => const AnaPencere(),
    ingilizceTurkce => const IngilizceTurkcePenceresi(),
    turkceIngilizce => const TurkceIngilizcePenceresi(),
    esAnlamlilar => const EsAnlamlilarPenceresi(),
    denetim => const DenetimEditoru(),
    klavye => const KlavyeSecimiPenceresi(),
    klavyeTuslari => const KlavyeTuslariPenceresi(),
    karakterListesi => const KarakterListesiPenceresi(),
    adamAsma => const AdamAsmaPenceresi(),
    hakkinda => const HakkindaPenceresi(),
    buSurum => const BuSurumPenceresi(),
  };
}

/// Pencerenin gri zemini; içerik ortalanır. Ekrana sığmadığı için küçültülmüş
/// pencerede içerik de küçülür.
class PencereZemini extends StatelessWidget {
  const PencereZemini({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: renkZemin,
    child: Center(
      child: FittedBox(fit: BoxFit.scaleDown, child: child),
    ),
  );
}

/// [bekle] ise açılan pencere kapanınca biter; o arada bu pencere kapanmaz ve
/// öne gelmez.
Future<void> pencereAc(BuildContext context, Pencere pencere, {String? baslik, bool bekle = false}) async {
  try {
    await pencereKanali.invokeMethod<void>('ac', {
      'ad': pencere.ad,
      'baslik': baslik ?? pencere.baslik,
      'en': pencere.boyut.width * goruntuKatsayisi,
      'boy': pencere.boyut.height * goruntuKatsayisi,
      if (bekle) 'bekle': true,
      if (pencere.enKucuk case final enKucuk?) ...{
        'enAzEn': enKucuk.width * goruntuKatsayisi,
        'enAzBoy': enKucuk.height * goruntuKatsayisi,
      },
    });
  } on MissingPluginException {
    if (!context.mounted) return;
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => pencere.govde(),
      ),
    );
  }
}

Future<void> pencereKapat(BuildContext context) async {
  final gezgin = Navigator.of(context);
  if (gezgin.canPop()) {
    gezgin.pop();
    return;
  }
  try {
    await pencereKanali.invokeMethod<void>('kapat');
  } on MissingPluginException {
    // Tek pencereyle açılmış, dönülecek yer yok.
  }
}

Future<void> pencereBasligi(String baslik) async {
  try {
    await pencereKanali.invokeMethod<void>('baslik', baslik);
  } on MissingPluginException {
    // Başlığı bu platformda değiştiren yerel kod henüz yok.
  }
}

/// Pencerenin içerik boyutunu (orijinal piksel) değiştirir, üst kenarı kalır.
Future<void> pencereBoyutu(Size boyut) async {
  try {
    await pencereKanali.invokeMethod<void>('boyut', {
      'en': boyut.width * goruntuKatsayisi,
      'boy': boyut.height * goruntuKatsayisi,
    });
  } on MissingPluginException {
    // Yerel kodu olmayan platformda içerik pencereye sığacak kadar küçülür.
  }
}

/// Adresi kullanıcının tarayıcısında, e-postayı posta programında açar; programın kendisi ağa bağlanmaz.
Future<void> tarayicidaAc(String adres) async {
  try {
    await pencereKanali.invokeMethod<void>('tarayicidaAc', adres);
  } on MissingPluginException {
    // Bu platformda karşılığı henüz yok; adres pencerede yazılı.
  }
}

/// Esc'in Tamam gibi kapattığı pencereler (WM_COMMAND 2).
class EscKapatir extends StatelessWidget {
  const EscKapatir({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: (_, olay) {
      if (olay is! KeyDownEvent || olay.logicalKey != LogicalKeyboardKey.escape) return KeyEventResult.ignored;
      pencereKapat(context);
      return KeyEventResult.handled;
    },
    child: child,
  );
}

/// Yalnız bilgi gösteren pencereler: Enter ve Esc, Tamam gibi kapatır.
class EnterEscKapatir extends StatelessWidget {
  const EnterEscKapatir({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: (_, olay) {
      if (olay is! KeyDownEvent ||
          (olay.logicalKey != LogicalKeyboardKey.escape && olay.logicalKey != LogicalKeyboardKey.enter)) {
        return KeyEventResult.ignored;
      }
      pencereKapat(context);
      return KeyEventResult.handled;
    },
    child: child,
  );
}

final _saklananlar = <String, int>{};

/// Pencereler ayrı motorlarda çalıştığı için, program açık kaldıkça geçerli
/// ayarları yerel kod tutar.
Future<void> sakla(String anahtar, int deger) async {
  _saklananlar[anahtar] = deger;
  try {
    await pencereKanali.invokeMethod<void>('sakla', {'anahtar': anahtar, 'deger': deger});
  } on MissingPluginException {
    // Bütün pencereler aynı motorda, [_saklananlar] yeter.
  }
}

Future<int?> saklananiOku(String anahtar) async {
  try {
    return await pencereKanali.invokeMethod<int>('oku', anahtar);
  } on MissingPluginException {
    return _saklananlar[anahtar];
  }
}
