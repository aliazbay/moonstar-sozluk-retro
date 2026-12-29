/// Pencere menüsü. Yazılar cikti/arayuz.txt'deki MENU kaynağından; ölçüler
/// referans/windows98/editor-menu-*.png'den (menüyü program değil Windows çizer).
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../dil/metin_islemleri.dart' show kucukHarf;
import 'win31.dart';

const double _k = 1.0 * goruntuKatsayisi;

const double menuCubuguYuksekligi = 19 * _k;
const double _ogeYuksekligi = 17 * _k;
const double _ayiracYuksekligi = 9 * _k;

/// Menüler ince "MS Sans Serif" ile yazılı. Microsoft Sans Serif onun ölçekli
/// hâli; Windows'ta da macOS'ta da kurulu gelir.
const _yazi = TextStyle(
  color: renkYazi,
  fontSize: 11 * _k,
  letterSpacing: -0.1 * _k,
  fontFamily: 'Microsoft Sans Serif',
  fontFamilyFallback: ['Arial', 'Helvetica'],
  fontWeight: FontWeight.normal,
);

/// Çubuktaki adlar orijinalde daha sık dizili.
final _cubukYazisi = _yazi.copyWith(letterSpacing: -0.3 * _k);

class MenuOgesi {
  /// [yazi]da `&` altı çizili harfi, `\t` kısayolu ayırır. [onSecildi] null ise
  /// soluk.
  const MenuOgesi(this.yazi, this.onSecildi);

  const MenuOgesi.ayirac() : yazi = '', onSecildi = null;

  final String yazi;
  final VoidCallback? onSecildi;

  bool get ayirac => yazi.isEmpty;
  String get etiket => yazi.split('\t').first;
  String get kisayol => yazi.contains('\t') ? yazi.split('\t').last : '';

  String? get harf {
    final yer = yazi.indexOf('&');
    return yer < 0 ? null : kucukHarf(yazi[yer + 1]);
  }
}

typedef Menu = ({String ad, List<MenuOgesi> Function() ogeler});

/// Menü çubuğu, altında [child]. Açılan menü [child]'ın üstüne çizilir.
class Win31MenuluAlan extends StatefulWidget {
  const Win31MenuluAlan({
    super.key,
    required this.menuler,
    this.menuAciliyor,
    required this.menuKapandi,
    required this.child,
  });

  final List<Menu> menuler;

  /// Menü çizilmeden önce beklenir (pano dolu mu diye bakmak gibi).
  final Future<void> Function()? menuAciliyor;

  /// Odağı geri vermek için.
  final VoidCallback menuKapandi;
  final Widget child;

  @override
  State<Win31MenuluAlan> createState() => Win31MenuluAlanState();
}

class Win31MenuluAlanState extends State<Win31MenuluAlan> {
  final _odak = FocusNode();
  final _anahtarlar = <GlobalKey>[];
  final _yigin = GlobalKey();
  int? _acik;
  int _secili = -1;
  List<MenuOgesi> _ogeler = const [];
  double _sol = 0;

  @override
  void dispose() {
    _odak.dispose();
    super.dispose();
  }

  Future<void> ac([int menu = 0]) async {
    await widget.menuAciliyor?.call();
    if (!mounted) return;
    final kutu = _anahtarlar[menu].currentContext!.findRenderObject()! as RenderBox;
    setState(() {
      _acik = menu;
      _ogeler = widget.menuler[menu].ogeler();
      _secili = 0;
      _sol = kutu.localToGlobal(Offset.zero, ancestor: _yigin.currentContext!.findRenderObject()).dx;
    });
    _odak.requestFocus();
  }

  void _kapat() {
    if (_acik == null) return;
    setState(() => _acik = null);
    widget.menuKapandi();
  }

  void _calistir(MenuOgesi oge) {
    if (oge.ayirac || oge.onSecildi == null) return;
    _kapat();
    oge.onSecildi!();
  }

  void _gez(int yon) {
    var i = _secili;
    do {
      i = (i + yon) % _ogeler.length;
    } while (_ogeler[i].ayirac);
    setState(() => _secili = i);
  }

  KeyEventResult _tus(FocusNode _, KeyEvent olay) {
    if (_acik == null || olay is KeyUpEvent) return KeyEventResult.ignored;
    switch (olay.logicalKey) {
      case LogicalKeyboardKey.escape || LogicalKeyboardKey.f10:
        _kapat();
      case LogicalKeyboardKey.arrowDown:
        _gez(1);
      case LogicalKeyboardKey.arrowUp:
        _gez(-1);
      case LogicalKeyboardKey.arrowRight:
        ac((_acik! + 1) % widget.menuler.length);
      case LogicalKeyboardKey.arrowLeft:
        ac((_acik! - 1) % widget.menuler.length);
      case LogicalKeyboardKey.enter:
        _calistir(_ogeler[_secili]);
      default:
        final harf = kucukHarf(olay.character ?? '');
        for (final oge in _ogeler) {
          if (harf.isNotEmpty && oge.harf == harf) {
            _calistir(oge);
            break;
          }
        }
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    while (_anahtarlar.length < widget.menuler.length) {
      _anahtarlar.add(GlobalKey());
    }
    return Focus(
      focusNode: _odak,
      skipTraversal: true,
      onKeyEvent: _tus,
      child: Stack(
        key: _yigin,
        children: [
          Positioned.fill(top: menuCubuguYuksekligi, child: widget.child),
          if (_acik != null)
            Positioned.fill(
              child: GestureDetector(behavior: HitTestBehavior.opaque, onTapDown: (_) => _kapat()),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: menuCubuguYuksekligi,
            child: ColoredBox(
              color: renkZemin,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                child: Row(children: [for (var i = 0; i < widget.menuler.length; i++) _ust(i)]),
              ),
            ),
          ),
          if (_acik != null) Positioned(left: _sol, top: menuCubuguYuksekligi, child: _acilan()),
        ],
      ),
    );
  }

  Widget _ust(int i) {
    final acik = _acik == i;
    return MouseRegion(
      key: _anahtarlar[i],
      onEnter: (_) {
        if (_acik != null && _acik != i) ac(i);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => acik ? _kapat() : ac(i),
        child: Container(
          height: menuCubuguYuksekligi,
          decoration: acik
              ? BoxDecoration(
                  border: Border(
                    top: win31Cizgi(renkKoyuKenar),
                    left: win31Cizgi(renkKoyuKenar),
                    right: win31Cizgi(renkAcikKenar),
                    bottom: win31Cizgi(renkAcikKenar),
                  ),
                )
              : null,
          padding: EdgeInsets.fromLTRB(6 * _k, acik ? _k : 0, 6 * _k, 0),
          alignment: Alignment.center,
          child: Text(widget.menuler[i].ad, key: Key('menu$i'), style: _cubukYazisi, softWrap: false),
        ),
      ),
    );
  }

  Widget _acilan() => DefaultTextStyle(
    style: _yazi,
    child: CustomPaint(
      painter: const _MenuCizici(),
      child: Padding(
        padding: const EdgeInsets.all(3 * _k),
        child: IntrinsicWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final (i, oge) in _ogeler.indexed) oge.ayirac ? const _Ayirac() : _satir(i, oge)],
          ),
        ),
      ),
    ),
  );

  Widget _satir(int i, MenuOgesi oge) {
    final secili = i == _secili, etkin = oge.onSecildi != null;
    final stil = _yazi.copyWith(
      color: !etkin
          ? renkKoyuKenar
          : secili
          ? renkSeciliYazi
          : renkYazi,
    );
    return MouseRegion(
      onEnter: (_) => setState(() => _secili = i),
      child: GestureDetector(
        key: Key(oge.etiket.replaceAll('&', '').trim()),
        behavior: HitTestBehavior.opaque,
        onTap: () => _calistir(oge),
        child: Container(
          height: _ogeYuksekligi,
          color: secili ? renkSecili : null,
          padding: const EdgeInsets.only(left: 21 * _k, right: 19 * _k),
          child: Row(
            children: [
              Expanded(child: Text.rich(_altiCizili(oge.etiket.trimRight()), style: stil, softWrap: false)),
              const SizedBox(width: 8 * _k),
              // Kısayollar aynı sütunda başlar.
              SizedBox(
                width: _kisayolEni,
                child: Text(oge.kisayol, style: stil, softWrap: false),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double get _kisayolEni {
    var en = 0.0;
    for (final oge in _ogeler) {
      final olcu = TextPainter(
        text: TextSpan(text: oge.kisayol, style: _yazi),
        textDirection: TextDirection.ltr,
      )..layout();
      if (olcu.width > en) en = olcu.width;
      olcu.dispose();
    }
    return en.ceilToDouble();
  }

  static TextSpan _altiCizili(String etiket) {
    final yer = etiket.indexOf('&');
    if (yer < 0) return TextSpan(text: etiket);
    return TextSpan(
      children: [
        TextSpan(text: etiket.substring(0, yer)),
        TextSpan(
          text: etiket[yer + 1],
          style: const TextStyle(decoration: TextDecoration.underline),
        ),
        TextSpan(text: etiket.substring(yer + 2)),
      ],
    );
  }
}

class _Ayirac extends StatelessWidget {
  const _Ayirac();

  @override
  Widget build(BuildContext context) => Container(
    height: _ayiracYuksekligi,
    alignment: Alignment.center,
    padding: const EdgeInsets.symmetric(horizontal: _k),
    child: Container(
      height: 2 * _k,
      decoration: BoxDecoration(
        border: Border(top: win31Cizgi(renkKoyuKenar), bottom: win31Cizgi(renkAcikKenar)),
      ),
    ),
  );
}

/// Kabarık çerçeve: dışta gri/siyah, içte beyaz/koyu gri.
class _MenuCizici extends CustomPainter {
  const _MenuCizici();

  @override
  void paint(Canvas canvas, Size size) {
    void kutu(double sol, double ust, double sag, double alt, Color renk) => canvas.drawRect(
      Rect.fromLTRB(sol * _k, ust * _k, size.width - sag * _k, size.height - alt * _k),
      Paint()
        ..color = renk
        ..isAntiAlias = false,
    );
    kutu(0, 0, 0, 0, renkKaraKenar);
    kutu(0, 0, 1, 1, renkZemin);
    kutu(1, 1, 1, 1, renkKoyuKenar);
    kutu(1, 1, 2, 2, renkAcikKenar);
    kutu(2, 2, 2, 2, renkZemin);
  }

  @override
  bool shouldRepaint(_MenuCizici eski) => false;
}
