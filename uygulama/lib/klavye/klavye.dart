/// Programın kendi klavyesi. Orijinal, bilgisayarın klavyesine bakmadan bu
/// düzenleri uygular (MTU.EXE 2. kesim 0x1b91): seçilen iki düzen arasında
/// Ctrl+F1 ile geçilir, her tuşun karakteri değiştirilebilir. Orijinal bunları
/// MTU.INI'de saklıyordu.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../denetim/veri_klasoru.dart';
import '../dil/dil_tablolari.dart';

/// Pencerelerin motorları ayrı; biri değiştirince öbürleri buradan öğrenir.
const klavyeKanali = MethodChannel('moonstar/klavye');

const _dosya = 'klavye.json';

/// Düzenlerdeki tuş sırası (US tuş kodu 0x29, 02-0d, 10-1b, 1e-28, 2b, 56,
/// 2c-35). Tuş gösterme penceresindeki düğmeler de bu sırada.
const klavyeTuslari = <PhysicalKeyboardKey>[
  PhysicalKeyboardKey.backquote,
  PhysicalKeyboardKey.digit1,
  PhysicalKeyboardKey.digit2,
  PhysicalKeyboardKey.digit3,
  PhysicalKeyboardKey.digit4,
  PhysicalKeyboardKey.digit5,
  PhysicalKeyboardKey.digit6,
  PhysicalKeyboardKey.digit7,
  PhysicalKeyboardKey.digit8,
  PhysicalKeyboardKey.digit9,
  PhysicalKeyboardKey.digit0,
  PhysicalKeyboardKey.minus,
  PhysicalKeyboardKey.equal,
  PhysicalKeyboardKey.keyQ,
  PhysicalKeyboardKey.keyW,
  PhysicalKeyboardKey.keyE,
  PhysicalKeyboardKey.keyR,
  PhysicalKeyboardKey.keyT,
  PhysicalKeyboardKey.keyY,
  PhysicalKeyboardKey.keyU,
  PhysicalKeyboardKey.keyI,
  PhysicalKeyboardKey.keyO,
  PhysicalKeyboardKey.keyP,
  PhysicalKeyboardKey.bracketLeft,
  PhysicalKeyboardKey.bracketRight,
  PhysicalKeyboardKey.keyA,
  PhysicalKeyboardKey.keyS,
  PhysicalKeyboardKey.keyD,
  PhysicalKeyboardKey.keyF,
  PhysicalKeyboardKey.keyG,
  PhysicalKeyboardKey.keyH,
  PhysicalKeyboardKey.keyJ,
  PhysicalKeyboardKey.keyK,
  PhysicalKeyboardKey.keyL,
  PhysicalKeyboardKey.semicolon,
  PhysicalKeyboardKey.quote,
  PhysicalKeyboardKey.backslash,
  PhysicalKeyboardKey.intlBackslash,
  PhysicalKeyboardKey.keyZ,
  PhysicalKeyboardKey.keyX,
  PhysicalKeyboardKey.keyC,
  PhysicalKeyboardKey.keyV,
  PhysicalKeyboardKey.keyB,
  PhysicalKeyboardKey.keyN,
  PhysicalKeyboardKey.keyM,
  PhysicalKeyboardKey.comma,
  PhysicalKeyboardKey.period,
  PhysicalKeyboardKey.slash,
];

typedef TusDurumu = ({bool shift, bool capsLock, bool alt});

class KlavyeDuzeni {
  KlavyeDuzeni._(this.ad, this.simgeler, this._katmanlar);

  final String ad;

  /// '1' olan tuş simgedir: CapsLock'a bakmaz. Alt'sız ve Alt'lı hâli.
  final List<String> simgeler;

  /// Küçük harf + Shift'li simge, büyük harf + Shift'siz simge, sonra aynı
  /// ikisinin Alt'lı hâli.
  final List<List<String>> _katmanlar;

  int _katman(int tus, TusDurumu d) {
    final simge = simgeler[d.alt ? 1 : 0][tus] == '1';
    final ikinci = simge ? !d.shift : d.shift != d.capsLock;
    return (d.alt ? 2 : 0) + (ikinci ? 1 : 0);
  }

  String karakter(int tus, TusDurumu d) => _katmanlar[_katman(tus, d)][tus];
}

class Klavye extends ChangeNotifier {
  Klavye._() {
    _ilkHal();
  }

  static final ortak = Klavye._();

  VeriKlasoru _klasor = VeriKlasoru.varsayilan();
  Future<void> _yazim = Future.value();

  late List<KlavyeDuzeni> duzenler;
  late int birinci;
  late int ikinci;

  /// Ctrl+F1 ile ikinci klavyeye geçildi.
  late bool ikincide;

  /// Tuş gösterme penceresinde işaretli olanlar.
  late TusDurumu gosterilen;

  /// ISO klavyeli Mac'lerde 1'in solundaki tuş ile Z'nin solundaki tuşun
  /// kodları yer değiştirir.
  bool isoMac = false;

  KlavyeDuzeni get etkin => duzenler[ikincide ? ikinci : birinci];

  /// Orijinal MTU.INI'deki değerler.
  void _ilkHal() {
    duzenler = [
      for (final d in klavyeDuzenleri) KlavyeDuzeni._(d.ad, d.simgeler, [for (final k in d.katmanlar) k.split('')]),
    ];
    birinci = 1;
    ikinci = 0;
    ikincide = false;
    gosterilen = (shift: false, capsLock: true, alt: false);
  }

  @visibleForTesting
  void sifirla([VeriKlasoru? klasor]) {
    _klasor = klasor ?? VeriKlasoru.varsayilan();
    _yazim = Future.value();
    isoMac = false;
    _ilkHal();
    notifyListeners();
  }

  Future<void> yukle() async {
    var haberGeldi = false;
    klavyeKanali.setMethodCallHandler((cagri) async {
      if (cagri.method != 'degisti') return;
      haberGeldi = true;
      _oku(cagri.arguments as String);
    });
    String? son;
    try {
      // Bu pencereyi açan, ayarı az önce değiştirmiş ama dosyaya henüz
      // yazmamış olabilir.
      son = await klavyeKanali.invokeMethod<String>('son');
      isoMac = await klavyeKanali.invokeMethod<bool>('isoMac') ?? false;
    } on MissingPluginException {
      // Bütün pencereler aynı motorda; isoMac yalnız macOS'a özgü.
    }
    son ??= await _klasor.oku(_dosya);
    if (son != null && !haberGeldi) _oku(son);
  }

  /// Tuşun düzenlerdeki yeri; düzenlerde olmayan tuşta -1.
  int tusYeri(PhysicalKeyboardKey tus) => klavyeTuslari.indexOf(
    !isoMac
        ? tus
        : tus == PhysicalKeyboardKey.backquote
        ? PhysicalKeyboardKey.intlBackslash
        : tus == PhysicalKeyboardKey.intlBackslash
        ? PhysicalKeyboardKey.backquote
        : tus,
  );

  void degistir() {
    ikincide = !ikincide;
    _degisti();
  }

  /// Birinci klavyeye de geçer.
  void sec(int birinci, int ikinci) {
    this.birinci = birinci;
    this.ikinci = ikinci;
    ikincide = false;
    _degisti();
  }

  void goster(TusDurumu d) {
    gosterilen = d;
    _degisti();
  }

  void ata(KlavyeDuzeni duzen, int tus, TusDurumu d, String karakter) {
    duzen._katmanlar[duzen._katman(tus, d)][tus] = karakter;
    _degisti();
  }

  Future<void> _degisti() async {
    notifyListeners();
    final metin = _yaz();
    try {
      await klavyeKanali.invokeMethod<void>('yay', metin);
    } on MissingPluginException {
      // Bütün pencereler aynı motorda.
    }
    // Üst üste gelen değişiklikler dosyaya sırayla yazılsın.
    Future<void> dosyaya([Object? _]) => _klasor.yaz(_dosya, metin);
    await (_yazim = _yazim.then(dosyaya, onError: dosyaya));
  }

  String _yaz() => const JsonEncoder.withIndent('  ').convert({
    'birinci': birinci,
    'ikinci': ikinci,
    'ikincide': ikincide,
    'shift': gosterilen.shift,
    'capsLock': gosterilen.capsLock,
    'alt': gosterilen.alt,
    'duzenler': [
      for (final d in duzenler) [for (final k in d._katmanlar) k.join()],
    ],
  });

  /// Bozuk ya da eksik değerlerin yerinde şimdiki değer kalır.
  void _oku(String metin) {
    final Object? veri;
    try {
      veri = jsonDecode(metin);
    } on FormatException {
      return;
    }
    if (veri is! Map<String, Object?>) return;
    T al<T>(String ad, T eski, [bool Function(T)? uygun]) {
      final deger = (veri as Map<String, Object?>)[ad];
      return deger is T && (uygun == null || uygun(deger)) ? deger : eski;
    }

    bool duzenNo(int n) => n >= 0 && n < duzenler.length;
    birinci = al('birinci', birinci, duzenNo);
    ikinci = al('ikinci', ikinci, duzenNo);
    ikincide = al('ikincide', ikincide);
    gosterilen = (
      shift: al('shift', gosterilen.shift),
      capsLock: al('capsLock', gosterilen.capsLock),
      alt: al('alt', gosterilen.alt),
    );
    final yeni = al<List<Object?>>('duzenler', const []);
    for (final (i, d) in duzenler.indexed) {
      final katmanlar = i < yeni.length ? yeni[i] : null;
      if (katmanlar is! List) continue;
      for (final (n, k) in d._katmanlar.indexed) {
        final satir = n < katmanlar.length ? katmanlar[n] : null;
        if (satir is String && satir.length == k.length) k.setAll(0, satir.split(''));
      }
    }
    notifyListeners();
  }
}
