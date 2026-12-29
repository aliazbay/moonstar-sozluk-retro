/// DLG kaynaklarındaki COMBO: seçileni gösteren kutu, ok düğmesi ve basınca
/// altında açılan liste (referans/windows98/paragraf-siralama.png).
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'noktali_cerceve.dart';
import 'win31.dart';
import 'win31_kaydirma_cubugu.dart';
import 'win31_liste.dart';

const double _k = 1.0 * goruntuKatsayisi;

class Win31AcilirListe extends StatefulWidget {
  const Win31AcilirListe({
    super.key,
    required this.genislik,
    required this.acikYukseklik,
    required this.ogeler,
    required this.secili,
    required this.onSecildi,
    this.ilkOdak = false,
  });

  final double genislik;

  /// Kapalı kutuyla birlikte açık hâlin yüksekliği (kaynaktaki boy).
  final double acikYukseklik;
  final List<String> ogeler;
  final int secili;
  final ValueChanged<int> onSecildi;
  final bool ilkOdak;

  static const double kapaliYukseklik = 24 * _k;

  @override
  State<Win31AcilirListe> createState() => _Win31AcilirListeState();
}

class _Win31AcilirListeState extends State<Win31AcilirListe> {
  final _odak = FocusNode();
  final _bag = LayerLink();
  final _acilan = OverlayPortalController();
  final _kaydirma = ScrollController();

  @override
  void dispose() {
    _odak.dispose();
    _kaydirma.dispose();
    super.dispose();
  }

  void _ac() {
    _odak.requestFocus();
    setState(_acilan.show);
    WidgetsBinding.instance.addPostFrameCallback((_) => listedeGoster(_kaydirma, widget.secili));
  }

  void _kapat() => setState(_acilan.hide);

  void _sec(int i) {
    if (i < 0 || i >= widget.ogeler.length) return;
    widget.onSecildi(i);
    if (_acilan.isShowing) listedeGoster(_kaydirma, i);
  }

  KeyEventResult _tus(FocusNode _, KeyEvent olay) {
    if (olay is KeyUpEvent) return KeyEventResult.ignored;
    final tus = olay.logicalKey;
    if (tus == LogicalKeyboardKey.arrowDown && HardwareKeyboard.instance.isAltPressed) {
      _acilan.isShowing ? _kapat() : _ac();
    } else if (tus == LogicalKeyboardKey.arrowUp || tus == LogicalKeyboardKey.arrowLeft) {
      _sec(widget.secili - 1);
    } else if (tus == LogicalKeyboardKey.arrowDown || tus == LogicalKeyboardKey.arrowRight) {
      _sec(widget.secili + 1);
    } else if (_acilan.isShowing && (tus == LogicalKeyboardKey.enter || tus == LogicalKeyboardKey.escape)) {
      _kapat();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _odak,
    autofocus: widget.ilkOdak,
    onKeyEvent: _tus,
    child: CompositedTransformTarget(
      link: _bag,
      child: OverlayPortal(
        controller: _acilan,
        overlayChildBuilder: _liste,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _acilan.isShowing ? _kapat() : _ac(),
          child: ListenableBuilder(
            listenable: _odak,
            builder: (context, _) => _kutu(_odak.hasFocus && !_acilan.isShowing),
          ),
        ),
      ),
    ),
  );

  Widget _kutu(bool odakli) => Container(
    width: widget.genislik,
    height: Win31AcilirListe.kapaliYukseklik,
    decoration: BoxDecoration(color: renkListeZemin, border: Border.fromBorderSide(win31Cizgi(renkKaraKenar))),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(_k),
            child: CustomPaint(
              foregroundPainter: odakli ? const NoktaliCerceve() : null,
              child: ColoredBox(
                color: odakli ? renkSecili : renkListeZemin,
                child: Center(
                  child: Text(
                    widget.ogeler[widget.secili],
                    maxLines: 1,
                    softWrap: false,
                    strutStyle: win31Satir,
                    style: win31YaziStili.copyWith(color: odakli ? renkSeciliYazi : renkYazi),
                  ),
                ),
              ),
            ),
          ),
        ),
        const Win31AcmaOku(),
      ],
    ),
  );

  Widget _liste(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTapDown: (_) => _kapat()),
      ),
      CompositedTransformFollower(
        link: _bag,
        offset: const Offset(0, Win31AcilirListe.kapaliYukseklik - _k),
        child: Align(
          alignment: Alignment.topLeft,
          child: Listener(
            onPointerUp: (_) => _kapat(),
            child: Win31Liste(
              genislik: widget.genislik,
              yukseklik: widget.acikYukseklik - Win31AcilirListe.kapaliYukseklik,
              ogeSayisi: widget.ogeler.length,
              ogeOlustur: (i) => widget.ogeler[i],
              seciliIndeks: widget.secili,
              onSecildi: widget.onSecildi,
              kaydirmaKontrolcusu: _kaydirma,
            ),
          ),
        ),
      ),
    ],
  );
}

/// Kutunun sağındaki aşağı ok.
class Win31AcmaOku extends StatelessWidget {
  const Win31AcmaOku({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: kaydirmaCubuguGenisligi,
    child: Win31KabartmaKare(child: CustomPaint(painter: OkCizici(false))),
  );
}
