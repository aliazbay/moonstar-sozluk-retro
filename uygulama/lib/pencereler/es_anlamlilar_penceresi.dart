/// DLG 2202 "Türkçe Eş Anlamlı Sözcükler" penceresinin karşılığı
/// (cikti/arayuz.txt satır 114-124).
library;

import 'package:flutter/widgets.dart';

import '../arayuz/dlg.dart';
import '../arayuz/win31.dart';
import '../arayuz/win31_liste.dart';
import '../arayuz/win31_metin_kutusu.dart';
import '../dil/dil_deposu.dart';
import '../dil/dil_motoru.dart';
import 'pencere_yonetimi.dart';

const esAnlamlilarBoyutu = Size(200.0 * dluPiksel, 160.0 * dluPiksel);

class EsAnlamlilarPenceresi extends StatefulWidget {
  const EsAnlamlilarPenceresi({super.key, this.ilkSozcuk = '', this.onDegistir});

  final String ilkSozcuk;

  /// Türkçe Denetim editöründen açılınca: seçilen sözcük metne konur. Tek başına
  /// açılan pencerede Değiştir soluktur.
  final ValueChanged<String>? onDegistir;

  @override
  State<EsAnlamlilarPenceresi> createState() => _EsAnlamlilarPenceresiState();
}

class _EsAnlamlilarPenceresiState extends State<EsAnlamlilarPenceresi> {
  DilMotoru? _motor;
  EsAnlamSonucu? _sonuc;
  int? _seciliGrup, _seciliSozcuk;

  final _arama = TextEditingController();
  final _grupKaydirma = ScrollController();
  final _sozcukKaydirma = ScrollController();

  List<AnlamGrubu> get _gruplar => _sonuc?.gruplar ?? const [];
  List<String> get _sozcukler => _seciliGrup == null ? const [] : _gruplar[_seciliGrup!].sozcukler;

  @override
  void initState() {
    super.initState();
    DilDeposu.yukle().then((motor) {
      if (!mounted) return;
      setState(() => _motor = motor);
      if (widget.ilkSozcuk.isNotEmpty) _ara(_arama.text = widget.ilkSozcuk);
    });
  }

  @override
  void dispose() {
    _arama.dispose();
    _grupKaydirma.dispose();
    _sozcukKaydirma.dispose();
    super.dispose();
  }

  void _ara(String metin) {
    setState(() => _sonuc = _motor!.esAnlamlilar(metin));
    _grupSec(_gruplar.isEmpty ? null : 0);
    if (_grupKaydirma.hasClients) _grupKaydirma.jumpTo(0);
  }

  void _grupSec(int? i) {
    setState(() {
      _seciliGrup = i;
      _seciliSozcuk = _sozcukler.isEmpty ? null : 0;
    });
    if (_sozcukKaydirma.hasClients) _sozcukKaydirma.jumpTo(0);
  }

  /// Çift tıklanan eş anlamlı aranır. Orijinal, çok sözcüklü olanın yalnız ilk
  /// sözcüğünü alıyor ("ne biçimde" -> "ne").
  void _sozcuguAra(int i) {
    final sozcuk = _sozcukler[i].split(' ').first;
    _arama.value = TextEditingValue(
      text: sozcuk,
      selection: TextSelection(baseOffset: 0, extentOffset: sozcuk.length),
    );
    _ara(sozcuk);
  }

  void _degistir() {
    final sozcuk = _sozcukler[_seciliSozcuk!];
    pencereKapat(context);
    widget.onDegistir!(sozcuk);
  }

  @override
  Widget build(BuildContext context) {
    final boyut = esAnlamlilarBoyutu * (1.0 * goruntuKatsayisi);
    if (_motor == null) return SizedBox.fromSize(size: boyut);
    return EscKapatir(
      child: SizedBox.fromSize(
        size: boyut,
        child: Stack(
          children: [
            Container(color: renkZemin),
            dlgCerceve('Sözcük', 6, 4, 90, 24),
            dlgKonum(
              10,
              16,
              68,
              10,
              Win31MetinKutusu(
                genislik: dlu(68),
                yukseklik: dlu(10),
                denetleyici: _arama,
                degisti: _ara,
                enCokHarf: 30,
              ),
            ),
            dlgCerceve('Kök Sözcük', 6, 34, 90, 24),
            dlgKonum(
              10,
              46,
              68,
              10,
              Text(
                _sonuc?.kok ?? '',
                key: const Key('kokSozcuk'),
                style: win31YaziStili,
                strutStyle: win31Satir,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
              ),
            ),
            dlgCerceve('Anlam Grupları', 6, 62, 90, 64),
            dlgKonum(
              10,
              75,
              82,
              52,
              Win31Liste(
                key: const Key('gruplar'),
                genislik: dlu(82),
                yukseklik: dlu(52),
                ogeSayisi: _gruplar.length,
                ogeOlustur: (i) => _gruplar[i].ad,
                seciliIndeks: _seciliGrup,
                onSecildi: _grupSec,
                kaydirmaKontrolcusu: _grupKaydirma,
              ),
            ),
            dlgCerceve('Eş Anlamları', 104, 4, 90, 152),
            dlgKonum(
              108,
              17,
              82,
              139,
              Win31Liste(
                key: const Key('esAnlamlilar'),
                genislik: dlu(82),
                yukseklik: dlu(139),
                ogeSayisi: _sozcukler.length,
                ogeOlustur: (i) => _sozcukler[i],
                seciliIndeks: _seciliSozcuk,
                onSecildi: (i) => setState(() => _seciliSozcuk = i),
                onCiftTiklandi: _sozcuguAra,
                kaydirmaKontrolcusu: _sozcukKaydirma,
              ),
            ),
            dlgDugme(501, 15, 132, onBasildi: () => pencereKapat(context)),
            dlgDugme(516, 55, 132, onBasildi: widget.onDegistir == null || _seciliSozcuk == null ? null : _degistir),
          ],
        ),
      ),
    );
  }
}
