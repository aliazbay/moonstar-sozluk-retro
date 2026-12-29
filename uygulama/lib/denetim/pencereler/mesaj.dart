/// Uyarı ve soru pencereleri, DLG 700-705.
library;

import 'package:flutter/widgets.dart';

import '../../arayuz/dlg.dart';
import '../../arayuz/win31.dart';
import '../../arayuz/win31_iletisim.dart';

/// Düğme numaraları.
const evet = 503, hayir = 504;

const _dikkat = 'D i k k a t';

/// Basılan düğmenin numarası; Esc ve çarpıda null, İptal (2) gibi.
Future<int?> _mesaj(
  BuildContext context, {
  String baslik = _dikkat,
  required int en,
  required int resim,
  required List<(int no, int x)> dugmeler,
  required List<(String metin, int x, int y)> yazilar,
}) => win31IletisimAc<int>(
  context,
  baslik: baslik,
  icBoyut: Size(en * dluPiksel, 64 * dluPiksel),
  konum: const Offset(120, 120),
  icerik: (context) => Stack(
    children: [
      dlgCerceve('', 5, -5, 28, 45),
      dlgResim(resim, 7, 6),
      for (final (metin, x, y) in yazilar) dlgYazi(metin, x, y, en - x, 10),
      for (final (i, (no, x)) in dugmeler.indexed)
        dlgDugme(no, x, 38, ilkOdak: i == 0, onBasildi: () => Navigator.of(context).pop(no)),
    ],
  ),
);

/// DLG 700
Future<int?> sozlukKayitSorusu(BuildContext context) => _mesaj(
  context,
  en: 164,
  resim: 499,
  dugmeler: const [(evet, 50), (hayir, 100)],
  yazilar: const [('Kullanıcı sözlükte değişiklik yapıldı !', 38, 12), ('Kayıt edilecek mi ?', 38, 22)],
);

/// DLG 701; [yazilislar] "kitap, kitab".
Future<int?> yumusamaSorusu(BuildContext context, String yazilislar) => _mesaj(
  context,
  baslik: 'Sessiz Yumuşaması',
  en: 164,
  resim: 499,
  dugmeler: const [(evet, 40), (hayir, 80), (2, 120)],
  yazilar: [(yazilislar, 38, 12), ('şeklinde yumuşar mı ?', 38, 22)],
);

/// DLG 702
Future<void> bulunamadi(BuildContext context, String aranan) => _mesaj(
  context,
  en: 140,
  resim: 498,
  dugmeler: const [(501, 54)],
  yazilar: [('"$aranan"', 38, 10), ('bulunamadı.', 38, 22)],
);

/// DLG 703
Future<int?> uzerineYazmaSorusu(BuildContext context, String ad) => _mesaj(
  context,
  en: 140,
  resim: 498,
  dugmeler: const [(evet, 54), (hayir, 94)],
  yazilar: [(ad, 38, 10), ('üzerine yazılacak', 38, 22)],
);

/// DLG 704
Future<int?> dosyaKayitSorusu(BuildContext context, String dosya) => _mesaj(
  context,
  en: 164,
  resim: 499,
  dugmeler: const [(evet, 44), (hayir, 84), (2, 124)],
  yazilar: [(dosya, 48, 10), ('Kayıt edilecek mi ?', 48, 22)],
);

/// DLG 705
Future<void> uyari(BuildContext context, String metin) =>
    _mesaj(context, en: 140, resim: 498, dugmeler: const [(501, 54)], yazilar: [(metin, 45, 20)]);
