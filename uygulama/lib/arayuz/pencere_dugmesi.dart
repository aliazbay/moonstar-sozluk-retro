/// DLG kaynaklarındaki PushBtn kontrolü: orijinal üç durumlu düğme resmiyle
/// (normal/basılı/odaklı). Resim numaraları
/// kaynak numarası + 1000 / 3000 / 5000.
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class PencereDugmesi extends StatefulWidget {
  const PencereDugmesi({
    super.key,
    required this.kaynakNo,
    required this.olcek,
    required this.onBasildi,
    this.ilkOdak = false,
    this.odak,
    this.etkin = true,
    this.solukResim,
    this.odakResmiVar = true,
  }) : assert(etkin || solukResim != null);

  final int kaynakNo;
  final int olcek;
  final VoidCallback onBasildi;

  /// Pencere açılınca odak bu düğmede mi olsun.
  final bool ilkOdak;

  /// Odağı dışarıdan yönetilecekse.
  final FocusNode? odak;

  final bool etkin;

  /// Etkin değilken gösterilen resim (araclar/resim_hazirla.py üretir).
  final String? solukResim;

  /// Harf düğmelerinin orijinalde odaklı resmi (5000'li) yok.
  final bool odakResmiVar;

  @override
  State<PencereDugmesi> createState() => _PencereDugmesiState();
}

class _PencereDugmesiState extends State<PencereDugmesi> {
  FocusNode? _kendiOdagi;
  FocusNode get _odak => widget.odak ?? (_kendiOdagi ??= FocusNode());
  bool _basiliMi = false;
  bool _odakliMi = false;

  String get _resimYolu {
    if (!widget.etkin) return 'assets/bitmap/${widget.solukResim}.png';
    if (_basiliMi) return 'assets/bitmap/${widget.kaynakNo + 3000}.png';
    if (_odakliMi && widget.odakResmiVar) return 'assets/bitmap/${widget.kaynakNo + 5000}.png';
    return 'assets/bitmap/${widget.kaynakNo + 1000}.png';
  }

  @override
  void dispose() {
    _kendiOdagi?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(PencereDugmesi eski) {
    super.didUpdateWidget(eski);
    if (!widget.etkin) _basiliMi = false;
  }

  KeyEventResult _tusaBasildi(FocusNode dugum, KeyEvent olay) {
    final tus = olay.logicalKey;
    if (olay is! KeyDownEvent || (tus != LogicalKeyboardKey.enter && tus != LogicalKeyboardKey.space)) {
      return KeyEventResult.ignored;
    }
    widget.onBasildi();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _odak,
      autofocus: widget.ilkOdak,
      canRequestFocus: widget.etkin,
      onFocusChange: (odakli) => setState(() => _odakliMi = odakli),
      onKeyEvent: _tusaBasildi,
      child: GestureDetector(
        onTapDown: widget.etkin
            ? (_) {
                _odak.requestFocus();
                setState(() => _basiliMi = true);
              }
            : null,
        onTapCancel: () => setState(() => _basiliMi = false),
        onTapUp: (_) => setState(() => _basiliMi = false),
        onTap: widget.etkin ? widget.onBasildi : null,
        child: Image.asset(
          _resimYolu,
          scale: 1 / widget.olcek,
          alignment: Alignment.topLeft,
          filterQuality: FilterQuality.none,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}
