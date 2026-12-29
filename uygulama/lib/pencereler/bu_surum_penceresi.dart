/// "Bu Sürüm Hakkında" penceresi. Orijinalde yok: orijinal Hakkında penceresi
/// (hakkinda_penceresi.dart) bozulmasın diye bu sürümün bilgisi ve programı
/// geliştiren Müjdat Özalp'in anısı ayrı pencerede. Görünümü orijinal
/// pencerelerin parçalarından.
///
/// Anma metnindeki bilgilerin kaynağı: Mehmet Kut, "MoonStar sözlük ve Müjdat
/// Özalp anısına", 20 Haziran 2018,
/// https://mehmetkut.com/2018/06/moonstar-sozluk-mujdat-ozalp-anisina-tr/
library;

import 'package:flutter/widgets.dart';

import '../arayuz/pencere_dugmesi.dart';
import '../arayuz/uc_boyutlu_cerceve.dart';
import '../arayuz/win31.dart';
import 'pencere_yonetimi.dart';

const buSurumBoyutu = Size(260 * dluPiksel, 256 * dluPiksel);

const _ad = 'MoonStar Türkçe Dil Kılavuzu Retro';
const _tanitim = "90'ların efsanevi MoonStar'ı, bugünün bilgisayarlarında.";

const _anma =
    'Aynı adlı firmanın kurucusu olan Müjdat Özalp tarafından geliştirilen '
    "MoonStar'ın Türkçe yazım denetimi, 1992 yılında duyurulduğunda alanının "
    'öncüsüydü.\n\n'
    'Özalp, 21 Ekim 1997 günü bir trafik kazasında, genç yaşta hayatını '
    'kaybetti. Ardında, bir kuşağın her gün kullandığı bir program bıraktı.\n\n'
    'Emeğine saygıyla, kendisini rahmetle anıyoruz.';

const _hazirlayan =
    'Merhaba,\n'
    'Bu programı benim gibi nostalji severler için tamamen '
    'aslına sadık kalarak hobi olarak güncelledim.\n\n'
    'Bu çalışma herhangi bir kâr amacı gütmemektedir. Telif ya da başka '
    'herhangi bir sebeple lütfen benimle iletişime geçmekten çekinmeyin.';

const _baglanti = 'github.com/aliazbay';
const _eposta = 'aliazbay10@gmail.com';

/// Windows 3.x yardım pencerelerindeki bağlantıların görünüşü: yeşil, altı
/// çizili. Metinden küçük.
final _baglantiStili = win31YaziStili.copyWith(
  fontSize: 9.0 * goruntuKatsayisi,
  height: 12 / 9,
  color: const Color(0xFF008000),
  decoration: TextDecoration.underline,
  decorationColor: const Color(0xFF008000),
);

const _kaynak = 'Kaynak: Mehmet Kut, mehmetkut.com (2018)';

class BuSurumPenceresi extends StatelessWidget {
  const BuSurumPenceresi({super.key});

  Widget _konum(num x, num y, num en, num boy, Widget child) =>
      Positioned(left: dlu(x), top: dlu(y), width: dlu(en), height: dlu(boy), child: child);

  Widget _yazi(num x, num y, num en, num boy, String yazi, {bool italik = false}) => _konum(
    x,
    y,
    en,
    boy,
    Text(
      yazi,
      style: italik ? win31YaziStili.copyWith(fontStyle: FontStyle.italic) : win31YaziStili,
      strutStyle: win31Satir,
    ),
  );

  Widget _bag(num x, num y, String yazi, String adres) => Positioned(
    left: dlu(x),
    top: dlu(y),
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => tarayicidaAc(adres),
        child: Text(yazi, style: _baglantiStili),
      ),
    ),
  );

  Widget _cerceve(String baslik, num y, num boy) =>
      _konum(6, y, 248, boy, UcBoyutluCerceve(baslik: baslik, genislik: dlu(248), yukseklik: dlu(boy)));

  @override
  Widget build(BuildContext context) {
    return EnterEscKapatir(
      child: SizedBox(
        width: buSurumBoyutu.width * goruntuKatsayisi,
        height: buSurumBoyutu.height * goruntuKatsayisi,
        child: Stack(
          children: [
            _konum(8, 10, 24, 24, const CokukCerceve()),
            _konum(
              12,
              14,
              16,
              16,
              Image.asset('assets/bitmap/ikon.png', fit: BoxFit.fill, filterQuality: FilterQuality.none),
            ),
            _yazi(40, 14, 214, 8, _ad),
            _yazi(40, 22, 214, 8, _tanitim, italik: true),
            _cerceve('Müjdat Özalp anısına', 36, 96),
            _yazi(12, 49, 237, 64, _anma),
            _yazi(12, 120, 237, 8, _kaynak),
            _cerceve('Hazırlayandan bir not', 136, 91),
            _yazi(12, 149, 237, 48, _hazirlayan),
            _yazi(12, 201, 237, 8, 'Sevgiler, Ali'),
            _bag(12, 212, _eposta, 'mailto:$_eposta'),
            _bag(12, 218, _baglanti, 'https://$_baglanti'),
            Positioned(
              left: dlu(114) + goruntuKatsayisi,
              top: dlu(232) + goruntuKatsayisi,
              width: 63.0 * goruntuKatsayisi,
              height: 39.0 * goruntuKatsayisi,
              child: PencereDugmesi(
                key: const Key('dugme501'),
                kaynakNo: 501,
                olcek: goruntuKatsayisi,
                ilkOdak: true,
                onBasildi: () => pencereKapat(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
