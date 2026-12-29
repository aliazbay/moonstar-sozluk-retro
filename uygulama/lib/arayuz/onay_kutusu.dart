/// DLG kaynaklarındaki CbxBtn: 7300/7301 resmi ve yazısı. Yerleşimi
/// [RadyoDugmesi] ile aynı (referans/windows98/denetim-opsiyonlar.png).
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'noktali_cerceve.dart';
import 'win31.dart';

const double _k = 1.0 * goruntuKatsayisi;

class OnayKutusu extends StatefulWidget {
  const OnayKutusu({super.key, required this.yazi, required this.secili, this.onDegisti, this.ilkOdak = false});

  final String yazi;
  final bool secili;

  /// null ise soluk ve değiştirilemez.
  final ValueChanged<bool>? onDegisti;
  final bool ilkOdak;

  @override
  State<OnayKutusu> createState() => _OnayKutusuState();
}

class _OnayKutusuState extends State<OnayKutusu> {
  final _odak = FocusNode();

  @override
  void dispose() {
    _odak.dispose();
    super.dispose();
  }

  void _degistir() => widget.onDegisti!(!widget.secili);

  @override
  Widget build(BuildContext context) {
    final etkin = widget.onDegisti != null;
    return Focus(
      focusNode: _odak,
      autofocus: widget.ilkOdak,
      canRequestFocus: etkin,
      onKeyEvent: (_, olay) {
        if (olay is! KeyDownEvent || olay.logicalKey != LogicalKeyboardKey.space) return KeyEventResult.ignored;
        _degistir();
        return KeyEventResult.handled;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: etkin
            ? () {
                _odak.requestFocus();
                _degistir();
              }
            : null,
        child: ListenableBuilder(
          listenable: _odak,
          builder: (context, _) => Stack(
            children: [
              Positioned(
                left: 0,
                top: 4 * _k,
                child: Image.asset(
                  'assets/bitmap/${widget.secili ? 7301 : 7300}.png',
                  scale: 1 / goruntuKatsayisi,
                  filterQuality: FilterQuality.none,
                  gaplessPlayback: true,
                ),
              ),
              Positioned(
                left: 18 * _k,
                top: 0,
                child: CustomPaint(
                  painter: _odak.hasFocus ? const NoktaliCerceve() : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(2 * _k, 2 * _k, 2 * _k, 3 * _k),
                    child: Text(
                      widget.yazi,
                      style: etkin ? win31YaziStili : win31YaziStili.copyWith(color: renkKoyuKenar),
                      strutStyle: win31Satir,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
