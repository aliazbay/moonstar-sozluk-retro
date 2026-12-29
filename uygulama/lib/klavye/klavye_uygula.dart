/// Basılan tuşu, içindeki yazı kutularına programın klavyesine göre yazar
/// (orijinalde bütün EDIT kutuları ve editör, 2. kesim 0x1a7d).
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'klavye.dart';

class KlavyeUygula extends StatelessWidget {
  const KlavyeUygula({super.key, required this.child});

  final Widget child;

  KeyEventResult _tus(FocusNode _, KeyEvent olay) {
    if (olay is KeyUpEvent) return KeyEventResult.ignored;
    final kutu = FocusManager.instance.primaryFocus?.context?.findAncestorStateOfType<EditableTextState>();
    if (kutu == null) return KeyEventResult.ignored;

    final basili = HardwareKeyboard.instance;
    if (basili.isControlPressed) {
      // Orijinal da yalnız Ctrl'ye bakar. macOS Ctrl+F1'i kendisi kullanıyorsa
      // Ctrl+Shift+F1 işe yarar.
      if (olay is! KeyDownEvent || olay.logicalKey != LogicalKeyboardKey.f1) return KeyEventResult.ignored;
      Klavye.ortak.degistir();
      SystemSound.play(SystemSoundType.alert);
      return KeyEventResult.handled;
    }

    // Sağ Alt (AltGr, Mac'te sağ Option) bilgisayarın kendi karakterlerini
    // yazar: orijinalde AltGr, Ctrl+Alt olarak geldiği için öyleydi.
    if (basili.isMetaPressed || basili.physicalKeysPressed.contains(PhysicalKeyboardKey.altRight)) {
      return KeyEventResult.ignored;
    }
    final tus = Klavye.ortak.tusYeri(olay.physicalKey);
    if (tus < 0) return KeyEventResult.ignored;

    final alt = basili.isAltPressed;
    final deger = kutu.textEditingValue;
    // Sonraki harfle birleşen işaretler (^ + a = â) ve birleşmekte olan harf
    // bilgisayarındır.
    if (deger.isComposingRangeValid || !alt && (olay.character ?? '').isEmpty) return KeyEventResult.ignored;

    final secim = deger.selection.isValid ? deger.selection : TextSelection.collapsed(offset: deger.text.length);
    final karakter = Klavye.ortak.etkin.karakter(tus, (
      shift: basili.isShiftPressed,
      capsLock: basili.lockModesEnabled.contains(KeyboardLockMode.capsLock),
      alt: alt,
    ));
    kutu.userUpdateTextEditingValue(
      TextEditingValue(
        text: deger.text.replaceRange(secim.start, secim.end, karakter),
        selection: TextSelection.collapsed(offset: secim.start + karakter.length),
      ),
      SelectionChangedCause.keyboard,
    );
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(canRequestFocus: false, onKeyEvent: _tus, child: child);
}
