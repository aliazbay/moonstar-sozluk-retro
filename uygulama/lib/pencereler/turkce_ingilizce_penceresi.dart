/// DLG 2201 "Türkçe İngilizce Sözlük" penceresinin karşılığı
/// (cikti/arayuz.txt satır 104-113). Yazılan sözcüğün kökü bulunur, sol liste
/// o kökün kaydındaki bütün terimleri kayıttaki sırayla gösterir
/// (referans/DENEME.md).
library;

import 'package:flutter/widgets.dart';

import '../arayuz/win31_liste.dart';
import '../dil/dil_deposu.dart';
import '../dil/dil_motoru.dart';
import 'pencere_yonetimi.dart';
import 'sozluk_yerlesimi.dart';

const turkceIngilizceBoyutu = sozlukBoyutu;

class TurkceIngilizcePenceresi extends StatefulWidget {
  const TurkceIngilizcePenceresi({super.key, this.ilkSozcuk = ''});

  final String ilkSozcuk;

  @override
  State<TurkceIngilizcePenceresi> createState() => _TurkceIngilizcePenceresiState();
}

class _TurkceIngilizcePenceresiState extends State<TurkceIngilizcePenceresi> {
  DilMotoru? _motor;
  List<TurkceTerim> _terimler = const [];
  int? _seciliTerim, _seciliKarsilik;

  final _arama = TextEditingController();
  final _solKaydirma = ScrollController();
  final _sagKaydirma = ScrollController();

  List<String> get _karsiliklar => _seciliTerim == null ? const [] : _terimler[_seciliTerim!].karsiliklar;

  @override
  void initState() {
    super.initState();
    DilDeposu.yukle().then((motor) {
      if (!mounted) return;
      setState(() => _motor = motor);
      if (widget.ilkSozcuk.isNotEmpty) _aramaDegisti(_arama.text = widget.ilkSozcuk);
    });
  }

  @override
  void dispose() {
    _arama.dispose();
    _solKaydirma.dispose();
    _sagKaydirma.dispose();
    super.dispose();
  }

  void _aramaDegisti(String metin) {
    final sonuc = _motor!.turkceIngilizce(metin);
    setState(() => _terimler = sonuc?.terimler ?? const []);
    _terimSec(sonuc?.secili);
    // Seçili terim görünmüyorsa liste ona kayar.
    if (_solKaydirma.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) => listedeGoster(_solKaydirma, _seciliTerim ?? 0));
    }
  }

  void _terimSec(int? i) {
    setState(() {
      _seciliTerim = i;
      _seciliKarsilik = _karsiliklar.isEmpty ? null : 0;
    });
    if (_sagKaydirma.hasClients) _sagKaydirma.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    if (_motor == null) return const SozlukYerlesimi.bos();
    return EscKapatir(
      child: SozlukYerlesimi(
        solBaslik: 'Türkçe Sözcükler',
        sagBaslik: 'İngilizce Karşılıklar',
        altBaslik: 'İngilizce Karşılık',
        aramaDenetleyici: _arama,
        aramaDegisti: _aramaDegisti,
        sol: SozlukListesi(
          ogeSayisi: _terimler.length,
          oge: (i) => _terimler[i].metin,
          secili: _seciliTerim,
          onSecildi: _terimSec,
          kaydirma: _solKaydirma,
        ),
        sag: SozlukListesi(
          ogeSayisi: _karsiliklar.length,
          oge: (i) => _karsiliklar[i],
          secili: _seciliKarsilik,
          onSecildi: (i) => setState(() => _seciliKarsilik = i),
          kaydirma: _sagKaydirma,
        ),
        altMetin: _seciliKarsilik == null ? '' : DilMotoru.numarasiz(_karsiliklar[_seciliKarsilik!]),
        onTamam: () => pencereKapat(context),
      ),
    );
  }
}
