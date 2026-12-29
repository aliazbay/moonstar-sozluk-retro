/// cikti/ingilizce-turkce.tsv içindeki tek bir satır: bir İngilizce sözcük ve
/// karşılıkları.
class KelimeGirdisi {
  const KelimeGirdisi({required this.ingilizce, required this.karsiliklar});

  final String ingilizce;

  /// Ham tanım '|' ile ayrılmış karşılıklara bölünmüş hâli. '•' ile başlayan
  /// bir karşılık yeni bir anlamın başladığını gösterir (cikti klasöründeki
  /// araclar/ingilizce_turkce_coz.py betiğinin başındaki biçim açıklamasına
  /// göre); işaret burada korunur, ekrana numara olarak
  /// anlam_bicimlendirici.dart çevirir.
  /// Tanımı çözülememiş (adresi 0) sözcüklerde bu liste boştur.
  final List<String> karsiliklar;

  static List<KelimeGirdisi> tsvDen(String icerik) {
    final satirlar = icerik.split('\n');
    final sonuc = <KelimeGirdisi>[];
    for (final satir in satirlar) {
      if (satir.isEmpty) continue;
      final sekmeIndeksi = satir.indexOf('\t');
      if (sekmeIndeksi == -1) continue;
      final soz = satir.substring(0, sekmeIndeksi);
      final tanim = satir.substring(sekmeIndeksi + 1);
      sonuc.add(
        KelimeGirdisi(
          ingilizce: soz,
          karsiliklar: tanim.isEmpty ? const [] : tanim.split('|'),
        ),
      );
    }
    return sonuc;
  }
}
