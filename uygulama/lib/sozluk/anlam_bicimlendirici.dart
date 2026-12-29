/// Bir sözcüğün '|' ile ayrılmış karşılıklarını (KelimeGirdisi.karsiliklar)
/// ekranda gösterilecek satırlara çevirir: '•' ile başlayan her karşılık yeni
/// bir anlamın başlangıcıdır; '•' olmayanlar bir önceki anlamın eş
/// karşılıklarıdır. Birden fazla anlam varsa her anlamın ilk karşılığı
/// numaralanır, aynı anlamın diğer karşılıkları girintili yazılır. Tek anlam
/// varsa numara/girinti kullanılmaz.
///
/// Boşluklar referans/ingilizce-turkce.jpg üzerinde ölçüldü: numaralı satır bir
/// boşlukla (" 1.yaşamak"), eş karşılık üç boşlukla ("   canlı") başlıyor,
/// numaradan sonra boşluk yok.
library;

class AnlamSatiri {
  const AnlamSatiri({required this.gorunenMetin, required this.temizMetin});

  /// Listede gösterilecek, numara/girinti içerebilen metin.
  final String gorunenMetin;

  /// '•', numara ve girinti olmadan, sade karşılık metni (alt kutuda
  /// gösterilecek hâli).
  final String temizMetin;
}

List<AnlamSatiri> anlamSatirlariOlustur(List<String> karsiliklar) {
  if (karsiliklar.isEmpty) return const [];

  final gruplar = <List<String>>[];
  for (final ham in karsiliklar) {
    if (ham.startsWith('•')) {
      gruplar.add([ham.substring(1)]);
    } else if (gruplar.isEmpty) {
      gruplar.add([ham]);
    } else {
      gruplar.last.add(ham);
    }
  }

  final tekAnlam = gruplar.length <= 1;
  final satirlar = <AnlamSatiri>[];
  for (var g = 0; g < gruplar.length; g++) {
    final grup = gruplar[g];
    for (var i = 0; i < grup.length; i++) {
      final temiz = grup[i];
      if (tekAnlam) {
        satirlar.add(AnlamSatiri(gorunenMetin: temiz, temizMetin: temiz));
      } else if (i == 0) {
        satirlar.add(AnlamSatiri(gorunenMetin: ' ${g + 1}.$temiz', temizMetin: temiz));
      } else {
        satirlar.add(AnlamSatiri(gorunenMetin: '   $temiz', temizMetin: temiz));
      }
    }
  }
  return satirlar;
}
