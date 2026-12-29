/// Denetimin kalıcı dosyaları: kullanıcı sözlükleri ve ayarlar. Orijinal
/// bunları kendi klasöründe (MTU.SOZ, MTU.INI) tutuyordu; burada işletim
/// sisteminin uygulamalara ayırdığı klasördedir.
library;

import 'dart:io';

class VeriKlasoru {
  /// null ise (klasörü bilinmeyen platform, testler) hiçbir şey diske yazılmaz,
  /// değişiklikler program açık kaldıkça geçerlidir.
  VeriKlasoru(this._klasor);

  factory VeriKlasoru.varsayilan() {
    final ortam = Platform.environment;
    if (ortam.containsKey('FLUTTER_TEST')) return VeriKlasoru(null);
    final (kok, alt) = switch (Platform.operatingSystem) {
      'macos' => (ortam['HOME'], 'Library/Application Support/MoonStar Retro'),
      'windows' => (ortam['APPDATA'], 'MoonStar Retro'),
      _ => (null, ''),
    };
    return VeriKlasoru(kok == null ? null : Directory('$kok/$alt'));
  }

  final Directory? _klasor;
  final _bellek = <String, String>{};

  File _dosya(String ad) => File('${_klasor!.path}/$ad');

  Future<String?> oku(String ad) async {
    if (_klasor == null) return _bellek[ad];
    final dosya = _dosya(ad);
    return await dosya.exists() ? dosya.readAsString() : null;
  }

  Future<void> yaz(String ad, String metin) async {
    if (_klasor == null) {
      _bellek[ad] = metin;
      return;
    }
    await _klasor.create(recursive: true);
    // Yarıda kesilirse eski dosya bozulmasın.
    final gecici = await _dosya('$ad.yeni').writeAsString(metin, flush: true);
    await gecici.rename(_dosya(ad).path);
  }

  Future<List<String>> adlar() async {
    if (_klasor == null) return _bellek.keys.toList();
    if (!await _klasor.exists()) return const [];
    return [
      await for (final d in _klasor.list())
        if (d is File) d.uri.pathSegments.last,
    ];
  }
}
