/// Dosya seçme ve yazma. Seçim pencereleri işletim sisteminindir: macOS
/// uygulamanın yalnız kullanıcının orada seçtiği dosyaya erişmesine izin verir.
/// Yerel kodu: macos/Runner/MainFlutterWindow.swift ve
/// windows/runner/pencere_yoneticisi.cpp.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../pencereler/pencere_yonetimi.dart';

typedef SecilenDosya = ({String yol, String ad});

/// Yerel kodu yazılmamış platformda dosya komutları soluk durur.
bool get dosyaIslemleriVar =>
    defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.windows;

/// Vazgeçilirse ya da dosya okunamazsa null; okunamadığını yerel kod söyler.
Future<({SecilenDosya dosya, Uint8List veri})?> dosyaSecVeOku() async {
  final sonuc = await pencereKanali.invokeMapMethod<String, Object?>('dosyaAc');
  if (sonuc == null) return null;
  return (dosya: (yol: sonuc['yol']! as String, ad: sonuc['ad']! as String), veri: sonuc['veri']! as Uint8List);
}

/// Yeni ad sorup yazar. Vazgeçilirse ya da yazılamazsa null.
Future<SecilenDosya?> dosyaFarkliYaz(String ad, Uint8List veri) async {
  final sonuc = await pencereKanali.invokeMapMethod<String, String>('dosyaFarkliYaz', {'ad': ad, 'veri': veri});
  return sonuc == null ? null : (yol: sonuc['yol']!, ad: sonuc['ad']!);
}

Future<bool> dosyaYaz(String yol, Uint8List veri) async =>
    await pencereKanali.invokeMethod<bool>('dosyaYaz', {'yol': yol, 'veri': veri}) ?? false;

/// Kurulu yazı tiplerinin adları.
Future<List<String>> fontAdlari() async {
  try {
    return await pencereKanali.invokeListMethod<String>('fontlar') ?? const [];
  } on MissingPluginException {
    return const ['Arial', 'Courier New', 'Times New Roman'];
  }
}
