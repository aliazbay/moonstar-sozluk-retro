import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  // FlutterAppDelegate burada pencere başlığını uygulama adıyla değiştiriyor;
  // başlık bu yüzden ondan sonra veriliyor. "Retro" eki bu sürüme ait.
  override func applicationWillFinishLaunching(_ notification: Notification) {
    super.applicationWillFinishLaunching(notification)
    mainFlutterWindow?.title = "MoonStar Türkçe Dil Kılavuzu Retro"
  }

  /// Uygulama menüsündeki "Bu Sürüm Hakkında".
  @IBAction func buSurumHakkinda(_ sender: Any?) {
    (mainFlutterWindow as? MainFlutterWindow)?.menudenAc("bu-surum")
  }

  /// Editörde kaydedilmemiş metin varken çıkılırsa önce ona sorulur.
  private var cikisOnaylandi = false

  override func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    guard !cikisOnaylandi, let ana = mainFlutterWindow as? MainFlutterWindow, ana.editorAcik else {
      return super.applicationShouldTerminate(sender)
    }
    ana.editoreSor { [weak self] ciksin in
      guard ciksin else { return }
      self?.cikisOnaylandi = true
      sender.terminate(nil)
    }
    return .terminateCancel
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
