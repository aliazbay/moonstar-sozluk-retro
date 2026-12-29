/// Editörün yazı alanı: seçim siyah zeminde beyaz, çubuk hep görünür
/// (referans/windows98/editor.png, denetle-*.png).
library;

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../arayuz/win31.dart';
import '../arayuz/win31_kaydirma_cubugu.dart';
import 'heceli_duzen.dart';

const double _k = 1.0 * goruntuKatsayisi;

const _bosluk = EdgeInsets.fromLTRB(20 * _k, 10 * _k, 10 * _k, 0);
const _imlecEni = 2 * _k;

final _secimStili = TextStyle(color: renkAcikKenar, background: Paint()..color = renkKaraKenar);

/// Seçimi odak başka penceredeyken de boyar: denetim penceresi açıkken hatalı
/// sözcük metinde seçili görünür.
class EditorDenetleyicisi extends TextEditingController {
  /// Heceleme açıkken satırları bölen; kapalıyken yazı alanı kendi böler.
  HeceliDuzen? duzen;

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final s = selection;
    if (duzen case final duzen?) return duzen.diz(text, s, style);
    if (!s.isValid || s.isCollapsed || withComposing && value.isComposingRangeValid) {
      return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    }
    return TextSpan(
      style: style,
      children: [
        TextSpan(text: s.textBefore(text)),
        TextSpan(text: s.textInside(text), style: _secimStili),
        TextSpan(text: s.textAfter(text)),
      ],
    );
  }
}

class MetinAlani extends StatefulWidget {
  const MetinAlani({
    super.key,
    required this.belgeNo,
    required this.denetleyici,
    required this.odak,
    required this.geriAl,
    required this.yazi,
    required this.ikiYanaYasla,
    required this.heceleme,
    required this.paragrafIsareti,
    required this.degisti,
  });

  /// Değişince İptal et'in geçmişi baştan başlar.
  final int belgeNo;
  final EditorDenetleyicisi denetleyici;
  final FocusNode odak;
  final UndoHistoryController geriAl;
  final TextStyle yazi;
  final bool ikiYanaYasla;
  final bool heceleme;
  final bool paragrafIsareti;

  /// Yalnız kullanıcı yazınca çağrılır.
  final ValueChanged<String> degisti;

  @override
  State<MetinAlani> createState() => MetinAlaniState();
}

class MetinAlaniState extends State<MetinAlani> {
  final _alan = GlobalKey();
  var _kaydirma = ScrollController();
  double _icerik = 0, _gorunur = 0;

  /// Satır aralığı: orijinalde 16 piksellik yazıda 20 piksel.
  double get _satir => widget.yazi.fontSize! * 1.25;

  StrutStyle get _strut => StrutStyle.fromTextStyle(widget.yazi, height: 1.25, forceStrutHeight: true);

  TextAlign get _hiza => widget.ikiYanaYasla && !widget.heceleme ? TextAlign.justify : TextAlign.start;

  /// [en]: yazı alanının genişliği.
  void _duzenle(double en) {
    final denetleyici = widget.denetleyici;
    if (!widget.heceleme) {
      denetleyici.duzen = null;
      return;
    }
    // Yazı alanı imlece de yer ayırır; yarım piksel ölçü yuvarlaması için.
    final genislik = math.max(1.0, en - _bosluk.horizontal - _imlecEni - 1 - .5);
    if (denetleyici.duzen?.ayni(widget.yazi, genislik, widget.ikiYanaYasla) ?? false) return;
    denetleyici.duzen = HeceliDuzen(
      yazi: widget.yazi,
      genislik: genislik,
      ikiYanaYasla: widget.ikiYanaYasla,
      secimStili: _secimStili,
    );
  }

  /// Yeni belgenin alanı eskisi sökülmeden kurulur; çubuğu ortak olamaz.
  @override
  void didUpdateWidget(MetinAlani eski) {
    super.didUpdateWidget(eski);
    if (eski.belgeNo == widget.belgeNo) return;
    final eskiKaydirma = _kaydirma;
    WidgetsBinding.instance.addPostFrameCallback((_) => eskiKaydirma.dispose());
    _kaydirma = ScrollController();
  }

  @override
  void dispose() {
    _kaydirma.dispose();
    super.dispose();
  }

  EditableTextState get _duzenleyici {
    EditableTextState? bulunan;
    void ara(Element e) {
      if (e is StatefulElement && e.state is EditableTextState) bulunan = e.state as EditableTextState;
      if (bulunan == null) e.visitChildren(ara);
    }

    ara(_alan.currentContext! as Element);
    return bulunan!;
  }

  RenderEditable get _cizim => _duzenleyici.renderEditable;

  /// Seçer; görünmüyorsa üstten dörtte bire gelecek kadar kaydırır.
  Future<void> sec(int bas, int son) async {
    widget.denetleyici.selection = TextSelection(baseOffset: bas, extentOffset: son);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_kaydirma.hasClients) return;
    final kutu = _cizim.getLocalRectForCaret(TextPosition(offset: bas));
    if (kutu.top >= 0 && kutu.bottom <= _cizim.size.height) return;
    final yer = _kaydirma.position;
    _kaydirma.jumpTo((yer.pixels + kutu.top - yer.viewportDimension / 4).clamp(0, yer.maxScrollExtent));
    await WidgetsBinding.instance.endOfFrame;
  }

  /// Seçili sözcüğün ekrandaki yeri.
  Rect? secimYeri() {
    final kutular = _cizim.getBoxesForSelection(widget.denetleyici.selection);
    if (kutular.isEmpty) return null;
    final yerel = kutular.map((k) => k.toRect()).reduce((a, b) => a.expandToInclude(b));
    return MatrixUtils.transformRect(_cizim.getTransformTo(null), yerel);
  }

  /// Metnin ekranda tuttuğu satır sayısı ve bir ekrana sığan satır.
  ({int metin, int ekran}) satirSayisi() {
    final cizim = _cizim;
    final ekran = (cizim.size.height / _satir).floor().clamp(1, 1000);
    if (widget.denetleyici.duzen case final duzen?) {
      return (metin: duzen.satirSayisi(widget.denetleyici.text), ekran: ekran);
    }
    final olcu = TextPainter(
      text: TextSpan(text: widget.denetleyici.text, style: widget.yazi),
      strutStyle: _strut,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: cizim.size.width - cizim.cursorWidth - 1);
    final satir = (olcu.height / _satir).round();
    olcu.dispose();
    return (metin: satir, ekran: ekran);
  }

  bool _olcuDegisti(ScrollMetricsNotification bildirim) {
    final m = bildirim.metrics;
    final icerik = m.maxScrollExtent + m.viewportDimension;
    if (icerik != _icerik || m.viewportDimension != _gorunur) {
      // Bildirim çizim sırasında gelebilir.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _icerik = icerik;
            _gorunur = m.viewportDimension;
          });
        }
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, alan) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ColoredBox(
            color: renkListeZemin,
            child: Stack(
              children: [
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (_, yazi) {
                      _duzenle(yazi.maxWidth);
                      return _yazi();
                    },
                  ),
                ),
                if (widget.paragrafIsareti || widget.heceleme)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ClipRect(
                        child: CustomPaint(
                          painter: _Isaretler(this, Listenable.merge([widget.denetleyici, _kaydirma])),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Win31KaydirmaCubugu(
          kontrolcu: _kaydirma,
          icerikYuksekligi: _icerik + alan.maxHeight - _gorunur,
          gorunurYukseklik: alan.maxHeight,
          satirYuksekligi: _satir,
        ),
      ],
    ),
  );

  Widget _yazi() => NotificationListener<ScrollMetricsNotification>(
    onNotification: _olcuDegisti,
    child: ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: TextSelectionTheme(
        // Seçimi denetleyici boyuyor.
        data: const TextSelectionThemeData(selectionColor: Color(0x00000000)),
        child: KeyedSubtree(
          key: _alan,
          child: TextField(
            key: ValueKey(widget.belgeNo),
            controller: widget.denetleyici,
            focusNode: widget.odak,
            undoController: widget.geriAl,
            scrollController: _kaydirma,
            scrollPhysics: const ClampingScrollPhysics(),
            onChanged: widget.degisti,
            autofocus: true,
            maxLines: null,
            expands: true,
            textAlignVertical: TextAlignVertical.top,
            keyboardType: TextInputType.multiline,
            autocorrect: false,
            enableSuggestions: false,
            smartDashesType: SmartDashesType.disabled,
            smartQuotesType: SmartQuotesType.disabled,
            contextMenuBuilder: null,
            style: widget.yazi,
            strutStyle: _strut,
            textAlign: _hiza,
            cursorColor: renkYazi,
            cursorWidth: _imlecEni,
            cursorHeight: _satir,
            cursorRadius: Radius.zero,
            cursorOpacityAnimates: false,
            decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: _bosluk),
          ),
        ),
      ),
    ),
  );
}

/// Metinde olmayıp ekranda görünenler: bölünen sözcüklerin tiresi (ve tireden
/// önceki harf) ile Genel Tanımlar > Paragraf işareti açıksa ¶.
class _Isaretler extends CustomPainter {
  _Isaretler(this.alan, Listenable yenile) : super(repaint: yenile);

  final MetinAlaniState alan;

  @override
  void paint(Canvas canvas, Size size) {
    final cizim = alan._cizim;
    final ilk = cizim.getPositionForPoint(cizim.localToGlobal(Offset.zero)).offset;
    final son = cizim.getPositionForPoint(cizim.localToGlobal(cizim.size.bottomRight(Offset.zero))).offset;

    void koy(int yer, String yazi, [TextStyle? stil]) {
      final isaret = TextPainter(
        text: TextSpan(text: yazi, style: alan.widget.yazi.merge(stil)),
        strutStyle: alan._strut,
        textDirection: TextDirection.ltr,
      )..layout();
      isaret.paint(canvas, cizim.getLocalRectForCaret(TextPosition(offset: yer)).topLeft + _bosluk.topLeft);
      isaret.dispose();
    }

    if (alan.widget.denetleyici.duzen case final duzen?) {
      for (final k in duzen.kesikler) {
        if (k.yer >= ilk && k.yer <= son) koy(k.yer, k.yazi, k.secili ? _secimStili : null);
      }
    }
    if (!alan.widget.paragrafIsareti) return;
    final metin = alan.widget.denetleyici.text;
    for (var i = metin.indexOf('\n', ilk); i >= 0 && i <= son; i = metin.indexOf('\n', i + 1)) {
      koy(i, '¶');
    }
  }

  @override
  bool shouldRepaint(_Isaretler eski) => true;
}
