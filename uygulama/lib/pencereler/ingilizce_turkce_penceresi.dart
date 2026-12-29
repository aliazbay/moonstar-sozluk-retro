/// DLG 2200 "İngilizce Türkçe Sözlük" penceresinin karşılığı
/// (cikti/arayuz.txt satır 94-103).
library;

import 'package:material_ui/material_ui.dart';

import '../sozluk/anlam_bicimlendirici.dart';
import '../sozluk/kelime_girdisi.dart';
import '../sozluk/sozluk_deposu.dart';
import 'pencere_yonetimi.dart';
import 'sozluk_yerlesimi.dart';

/// DLG 2200 'İngilizce Türkçe Sözlük' 199 173
const ingilizceTurkceBoyutu = sozlukBoyutu;

class IngilizceTurkcePenceresi extends StatefulWidget {
  const IngilizceTurkcePenceresi({super.key, this.ilkSozcuk = ''});

  final String ilkSozcuk;

  @override
  State<IngilizceTurkcePenceresi> createState() => IngilizceTurkcePenceresiState();
}

class IngilizceTurkcePenceresiState extends State<IngilizceTurkcePenceresi> {
  List<KelimeGirdisi> _girdiler = const [];
  bool _yukleniyor = true;

  /// Arama kutusuyla yazılanla başlayan sözcüklerin `_girdiler` içindeki
  /// indeksleri (orijinal sıra korunur). Liste kaymaz; sadece bu süzülmüş
  /// altküme gösterilir.
  List<int> _suzulmusIndeksler = const [];

  /// `_suzulmusIndeksler` içindeki seçili satır (soldaki liste için).
  int? _seciliSatir;

  int? _seciliKarsilikIndeks;

  final _aramaDenetleyici = TextEditingController();
  final _solKaydirma = ScrollController();
  final _sagKaydirma = ScrollController();

  @override
  void initState() {
    super.initState();
    SozlukDeposu.yukle().then((girdiler) {
      if (!mounted) return;
      setState(() {
        _girdiler = girdiler;
        _yukleniyor = false;
        _aramaDenetleyici.text = widget.ilkSozcuk;
        _suzulmusIndeksler = SozlukDeposu.onekeGoreSuz(girdiler, widget.ilkSozcuk);
        _ilkiniSec();
      });
    });
  }

  /// Orijinaldeki gibi ilk eşleşen sözcük ve onun ilk karşılığı seçili gelir
  /// (referans/NOTLAR.md).
  void _ilkiniSec() {
    _seciliSatir = _suzulmusIndeksler.isEmpty ? null : 0;
    _ilkKarsiligiSec();
  }

  void _ilkKarsiligiSec() {
    final satir = _seciliSatir;
    final bos = satir == null || _girdiler[_suzulmusIndeksler[satir]].karsiliklar.isEmpty;
    _seciliKarsilikIndeks = bos ? null : 0;
    if (_sagKaydirma.hasClients) _sagKaydirma.jumpTo(0);
  }

  @override
  void dispose() {
    _aramaDenetleyici.dispose();
    _solKaydirma.dispose();
    _sagKaydirma.dispose();
    super.dispose();
  }

  void _aramaDegisti(String metin) {
    if (_girdiler.isEmpty) return;
    setState(() {
      _suzulmusIndeksler = SozlukDeposu.onekeGoreSuz(_girdiler, metin);
      _ilkiniSec();
    });
    if (_solKaydirma.hasClients) _solKaydirma.jumpTo(0);
  }

  void _solOgeSecildi(int satir) {
    setState(() {
      _seciliSatir = satir;
      _ilkKarsiligiSec();
    });
    _aramaDenetleyici.text = _girdiler[_suzulmusIndeksler[satir]].ingilizce;
  }

  void _sagOgeSecildi(int indeks) {
    setState(() => _seciliKarsilikIndeks = indeks);
  }

  @override
  Widget build(BuildContext context) {
    if (_yukleniyor) {
      return const SozlukYerlesimi.bos();
    }

    final seciliGirdi = _seciliSatir != null ? _girdiler[_suzulmusIndeksler[_seciliSatir!]] : null;
    final anlamSatirlari = seciliGirdi == null ? const <AnlamSatiri>[] : anlamSatirlariOlustur(seciliGirdi.karsiliklar);
    final seciliKarsilikMetni = _seciliKarsilikIndeks != null ? anlamSatirlari[_seciliKarsilikIndeks!].temizMetin : '';

    return SozlukYerlesimi(
      solBaslik: 'İngilizce Sözcükler',
      sagBaslik: 'Türkçe Karşılıklar',
      altBaslik: 'Türkçe Karşılık',
      aramaDenetleyici: _aramaDenetleyici,
      aramaDegisti: _aramaDegisti,
      sol: SozlukListesi(
        ogeSayisi: _suzulmusIndeksler.length,
        oge: (i) => _girdiler[_suzulmusIndeksler[i]].ingilizce,
        secili: _seciliSatir,
        onSecildi: _solOgeSecildi,
        kaydirma: _solKaydirma,
      ),
      sag: SozlukListesi(
        ogeSayisi: anlamSatirlari.length,
        oge: (i) => anlamSatirlari[i].gorunenMetin,
        secili: _seciliKarsilikIndeks,
        onSecildi: _sagOgeSecildi,
        kaydirma: _sagKaydirma,
      ),
      altMetin: seciliKarsilikMetni,
      onTamam: () => pencereKapat(context),
    );
  }
}
