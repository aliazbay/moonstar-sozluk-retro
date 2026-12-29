import Carbon
import Cocoa
import FlutterMacOS

/// Ana pencere (MoonStar Türkçe Dil Kılavuzu). Düğmelerin açtığı pencereleri de
/// yönetir: orijinaldeki gibi her biri ayrı penceredir ve kendi Flutter
/// motorunda çalışır (bkz. lib/pencereler/pencere_yonetimi.dart).
class MainFlutterWindow: NSWindow, NSWindowDelegate {
  private var altPencereler: [String: NSWindow] = [:]
  private var altKanallar: [String: FlutterMethodChannel] = [:]
  private var anaKanal: FlutterMethodChannel?

  /// Pencerelerin klavye kanalları (lib/klavye/klavye.dart).
  private var klavyeKanallari: [String: FlutterMethodChannel] = [:]

  /// Son klavye ayarı; yeni açılan pencere bununla başlar.
  private var sonKlavye: Any?

  /// Kapanınca açana haber verilecek pencereler ve onları açanlar.
  private var bekleyenler: [String: (acan: NSWindow?, sonuc: FlutterResult)] = [:]

  /// Çalan ses. Orijinaldeki gibi yeni ses öncekini keser.
  private var ses: NSSound?

  /// Program açık kaldıkça geçerli ayarlar (pencerelerin motorları ayrı).
  private var saklananlar: [String: Int] = [:]

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    // 350x247 orijinal piksel (lib/pencereler/ana_pencere.dart), ekranda keskin
    // görünmesi için 2 kat büyütülüyor (goruntuKatsayisi). "Bu Sürüm Hakkında"
    // şeridi görünecekse pencere baştan o boyda açılır: açılırken büyütülünce
    // macOS 26, eski başlık çubuğunun yerindeki tıklamaları yutuyor.
    let basildi = NSHomeDirectory() + "/Library/Application Support/MoonStar Retro/bu-surum-goruldu"
    let serit = FileManager.default.fileExists(atPath: basildi) ? 0 : 32
    self.setContentSize(NSSize(width: 350 * 2, height: (247 + serit) * 2))
    self.styleMask.remove(.resizable)
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)
    anaKanal = kanalKur(flutterViewController)
    klavyeKanaliKur("ana", flutterViewController)

    super.awakeFromNib()
  }

  /// Ana pencere kapanınca program kapanır, açık alt pencere kalmaz.
  override func close() {
    altPencereler.values.forEach { $0.close() }
    super.close()
  }

  /// Türkçe Denetim editörü; kaydedilmemiş metni olabilir.
  private static let editor = "turkce-denetim"

  var editorAcik: Bool { altPencereler[Self.editor] != nil }

  /// Editöre kapanıp kapanamayacağını sorar; gerekirse o da kullanıcıya sorar.
  /// Editör açık değilse yanıt hemen olumludur.
  func editoreSor(_ yanit: @escaping (Bool) -> Void) {
    guard let pencere = altPencereler[Self.editor], let kanal = altKanallar[Self.editor] else {
      yanit(true)
      return
    }
    pencere.deminiaturize(nil)
    pencere.makeKeyAndOrderFront(nil)
    kanal.invokeMethod("kapatmaIstegi", arguments: nil) { yanit($0 as? Bool ?? true) }
  }

  /// Ana pencereyi kapatmak editörü de kapatacağı için ikisinde de sorulur.
  func windowShouldClose(_ pencere: NSWindow) -> Bool {
    if let ustteki = bekleten(pencere) {
      ustteki.makeKeyAndOrderFront(nil)
      return false
    }
    guard editorAcik, pencere === self || pencere === altPencereler[Self.editor] else { return true }
    editoreSor { kapansin in
      if kapansin { pencere.close() }
    }
    return false
  }

  /// Pencerenin başlığını ve boyutunu Dart bilir; açma isteği oradan geri gelir.
  func menudenAc(_ ad: String) {
    anaKanal?.invokeMethod("menudenAc", arguments: ad)
  }

  @discardableResult
  private func kanalKur(_ denetleyici: FlutterViewController) -> FlutterMethodChannel {
    let kanal = FlutterMethodChannel(
      name: "moonstar/pencere", binaryMessenger: denetleyici.engine.binaryMessenger)
    kanal.setMethodCallHandler { [weak self, weak denetleyici] cagri, sonuc in
      switch cagri.method {
      case "ac":
        guard let p = cagri.arguments as? [String: Any],
          let ad = p["ad"] as? String, let baslik = p["baslik"] as? String,
          let en = p["en"] as? Double, let boy = p["boy"] as? Double
        else {
          sonuc(FlutterError(code: "parametre", message: "Eksik pencere bilgisi", details: nil))
          return
        }
        var enKucuk: NSSize?
        if let enAzEn = p["enAzEn"] as? Double, let enAzBoy = p["enAzBoy"] as? Double {
          enKucuk = NSSize(width: enAzEn, height: enAzBoy)
        }
        let acan = denetleyici?.view.window
        let bekle = p["bekle"] as? Bool ?? false
        self?.altPencereAc(
          ad: ad, baslik: baslik, boyut: NSSize(width: en, height: boy), enKucuk: enKucuk,
          ustunde: bekle ? acan : nil)
        if bekle {
          self?.bekleyenler[ad] = (acan, sonuc)
        } else {
          sonuc(nil)
        }
      case "baslik":
        if let baslik = cagri.arguments as? String { denetleyici?.view.window?.title = baslik }
        sonuc(nil)
      case "boyut":
        guard let p = cagri.arguments as? [String: Any],
          let en = p["en"] as? Double, let boy = p["boy"] as? Double
        else {
          sonuc(FlutterError(code: "parametre", message: "Eksik boyut bilgisi", details: nil))
          return
        }
        sonuc(nil)
        // Boyut değişince ana iş parçacığı yeni kareyi bekler; çağrı önce bitsin.
        DispatchQueue.main.async {
          guard let pencere = denetleyici?.view.window else { return }
          let icerik = NSRect(origin: .zero, size: NSSize(width: en, height: boy))
          let yeni = pencere.frameRect(forContentRect: icerik).size
          if yeni == pencere.frame.size { return }
          pencere.setFrame(
            NSRect(origin: NSPoint(x: pencere.frame.minX, y: pencere.frame.maxY - yeni.height), size: yeni),
            display: true)
        }
      case "kapat":
        sonuc(nil)
        // Motor kendi çağrısının içinde kapanmasın.
        DispatchQueue.main.async { denetleyici?.view.window?.close() }
      case "ses":
        guard let veri = cagri.arguments as? FlutterStandardTypedData,
          let yeni = NSSound(data: veri.data)
        else {
          sonuc(FlutterError(code: "ses", message: "Ses okunamadı", details: nil))
          return
        }
        self?.ses?.stop()
        self?.ses = yeni
        yeni.play()
        sonuc(nil)
      case "dosyaAc":
        dosyaAc(denetleyici?.view.window, sonuc)
      case "dosyaFarkliYaz":
        guard let p = cagri.arguments as? [String: Any], let ad = p["ad"] as? String,
          let veri = p["veri"] as? FlutterStandardTypedData
        else {
          sonuc(FlutterError(code: "parametre", message: "Eksik dosya bilgisi", details: nil))
          return
        }
        dosyaFarkliYaz(denetleyici?.view.window, ad, veri.data, sonuc)
      case "dosyaYaz":
        guard let p = cagri.arguments as? [String: Any], let yol = p["yol"] as? String,
          let veri = p["veri"] as? FlutterStandardTypedData
        else {
          sonuc(FlutterError(code: "parametre", message: "Eksik dosya bilgisi", details: nil))
          return
        }
        sonuc(yaz(veri.data, URL(fileURLWithPath: yol), denetleyici?.view.window))
      case "fontlar":
        sonuc(NSFontManager.shared.availableFontFamilies)
      case "tarayicidaAc":
        guard let adres = cagri.arguments as? String, let url = URL(string: adres),
          url.scheme == "https" || url.scheme == "mailto"
        else {
          sonuc(FlutterError(code: "adres", message: "Geçersiz adres", details: nil))
          return
        }
        NSWorkspace.shared.open(url)
        sonuc(nil)
      case "sakla":
        guard let p = cagri.arguments as? [String: Any],
          let anahtar = p["anahtar"] as? String, let deger = p["deger"] as? Int
        else {
          sonuc(FlutterError(code: "parametre", message: "Eksik ayar bilgisi", details: nil))
          return
        }
        self?.saklananlar[anahtar] = deger
        sonuc(nil)
      case "oku":
        sonuc((cagri.arguments as? String).flatMap { self?.saklananlar[$0] })
      default:
        sonuc(FlutterMethodNotImplemented)
      }
    }
    return kanal
  }

  /// Bir pencerede değişen klavye ayarı öbürlerine de gider.
  private func klavyeKanaliKur(_ ad: String, _ denetleyici: FlutterViewController) {
    let kanal = FlutterMethodChannel(
      name: "moonstar/klavye", binaryMessenger: denetleyici.engine.binaryMessenger)
    kanal.setMethodCallHandler { [weak self] cagri, sonuc in
      switch cagri.method {
      case "yay":
        self?.sonKlavye = cagri.arguments
        self?.klavyeKanallari.forEach { if $0.key != ad { $0.value.invokeMethod("degisti", arguments: cagri.arguments) } }
        sonuc(nil)
      case "son":
        sonuc(self?.sonKlavye)
      case "isoMac":
        sonuc(KBGetLayoutType(Int16(LMGetKbdType())) == UInt32(kKeyboardISO))
      default:
        sonuc(FlutterMethodNotImplemented)
      }
    }
    klavyeKanallari[ad] = kanal
  }

  /// [pencere]'nin üstünde açılmış ve onu bekleten pencere.
  private func bekleten(_ pencere: NSWindow) -> NSWindow? {
    bekleyenler.first { $0.value.acan === pencere }.flatMap { altPencereler[$0.key] }
  }

  func windowDidBecomeKey(_ bildirim: Notification) {
    guard let pencere = bildirim.object as? NSWindow, let ustteki = bekleten(pencere) else { return }
    DispatchQueue.main.async { ustteki.makeKeyAndOrderFront(nil) }
  }

  private func altPencereAc(
    ad: String, baslik: String, boyut: NSSize, enKucuk: NSSize?, ustunde: NSWindow?
  ) {
    if let acik = altPencereler[ad] {
      acik.makeKeyAndOrderFront(nil)
      return
    }

    let proje = FlutterDartProject()
    proje.dartEntrypointArguments = [ad]
    let denetleyici = FlutterViewController(project: proje)
    RegisterGeneratedPlugins(registry: denetleyici)
    altKanallar[ad] = kanalKur(denetleyici)
    klavyeKanaliKur(ad, denetleyici)

    let pencere = NSWindow(contentViewController: denetleyici)
    pencere.styleMask = [.titled, .closable]
    pencere.title = baslik
    pencere.isReleasedWhenClosed = false
    pencere.identifier = NSUserInterfaceItemIdentifier(ad)
    pencere.delegate = self
    if let enKucuk {
      pencere.styleMask.formUnion([.miniaturizable, .resizable])
      pencere.contentMinSize = enKucuk
      let enFazla = enBuyukIcerik(pencere) ?? boyut
      pencere.setContentSize(
        NSSize(width: min(boyut.width, enFazla.width), height: min(boyut.height, enFazla.height)))
    } else {
      pencere.setContentSize(sigdir(boyut, pencere))
    }
    pencere.setFrameOrigin(
      ustunde.map { ustPencereKonumu(pencere.frame.size, $0) } ?? altPencereKonumu(pencere.frame.size))
    altPencereler[ad] = pencere
    ustunde?.addChildWindow(pencere, ordered: .above)
    pencere.makeKeyAndOrderFront(nil)
  }

  private func enBuyukIcerik(_ pencere: NSWindow) -> NSSize? {
    guard let alan = (self.screen ?? NSScreen.main)?.visibleFrame else { return nil }
    return pencere.contentRect(forFrameRect: alan).size
  }

  /// Ekrana sığmayan pencere oranı korunarak küçülür, içeriği de onunla küçülür.
  private func sigdir(_ boyut: NSSize, _ pencere: NSWindow) -> NSSize {
    guard let enFazla = enBuyukIcerik(pencere) else { return boyut }
    let oran = min(1, enFazla.width / boyut.width, enFazla.height / boyut.height)
    return NSSize(width: (boyut.width * oran).rounded(.down), height: (boyut.height * oran).rounded(.down))
  }

  /// Ana pencerenin sağında, üstleri hizalı; sığmazsa ekranın içine kaydırılır.
  private func altPencereKonumu(_ boyut: NSSize) -> NSPoint {
    let alan = (self.screen ?? NSScreen.main)?.visibleFrame ?? self.frame
    let x = min(self.frame.maxX + 16, alan.maxX - boyut.width)
    let y = max(self.frame.maxY - boyut.height, alan.minY)
    return NSPoint(x: max(x, alan.minX), y: y)
  }

  /// Açanın üstünde ortalı, başlığı görünecek kadar aşağıda.
  private func ustPencereKonumu(_ boyut: NSSize, _ acan: NSWindow) -> NSPoint {
    let alan = (acan.screen ?? NSScreen.main)?.visibleFrame ?? acan.frame
    let x = min(acan.frame.midX - boyut.width / 2, alan.maxX - boyut.width)
    let y = max(acan.frame.maxY - 60 - boyut.height, alan.minY)
    return NSPoint(x: max(x, alan.minX), y: y)
  }

  func windowWillClose(_ notification: Notification) {
    guard let pencere = notification.object as? NSWindow, let ad = pencere.identifier?.rawValue,
      altPencereler[ad] === pencere
    else { return }
    altPencereler[ad] = nil
    altKanallar[ad] = nil
    klavyeKanallari[ad] = nil
    pencere.parent?.removeChildWindow(pencere)
    if let bekleyen = bekleyenler.removeValue(forKey: ad) {
      bekleyen.sonuc(nil)
      bekleyen.acan?.makeKeyAndOrderFront(nil)
    }
    sonra(birak: pencere)
  }

  /// Flutter çizdiği kareyi ekrana bir sonraki tazelemede koyar; motor o arada
  /// yok olursa program çöker (FlutterCompositor::Present). Kapanan pencere
  /// çizmeyi bıraktığını söyleyene, son karesi de gidene kadar motoru tutulur
  /// (lib/pencereler/cizim_durdurucu.dart).
  private func sonra(birak pencere: NSWindow) {
    guard let denetleyici = pencere.contentViewController as? FlutterViewController else { return }
    FlutterMethodChannel(name: "moonstar/cizim", binaryMessenger: denetleyici.engine.binaryMessenger)
      .invokeMethod("birak", arguments: nil) { _ in
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
          withExtendedLifetime((pencere, denetleyici)) {}
        }
      }
  }
}

// Dosya işlemleri (lib/denetim/dosya_islemleri.dart). Kum havuzu yalnız
// kullanıcının bu pencerelerde seçtiği dosyalara izin verir.

private func dosyaAc(_ pencere: NSWindow?, _ sonuc: @escaping FlutterResult) {
  guard let pencere else {
    sonuc(nil)
    return
  }
  let panel = NSOpenPanel()
  panel.canChooseDirectories = false
  panel.allowsMultipleSelection = false
  panel.beginSheetModal(for: pencere) { yanit in
    guard yanit == .OK, let url = panel.url else {
      sonuc(nil)
      return
    }
    do {
      let veri = try Data(contentsOf: url)
      sonuc(["yol": url.path, "ad": url.lastPathComponent, "veri": FlutterStandardTypedData(bytes: veri)])
    } catch {
      sonuc(nil)
      hatayiGoster(error, pencere)
    }
  }
}

private func dosyaFarkliYaz(
  _ pencere: NSWindow?, _ ad: String, _ veri: Data, _ sonuc: @escaping FlutterResult
) {
  guard let pencere else {
    sonuc(nil)
    return
  }
  let panel = NSSavePanel()
  panel.nameFieldStringValue = ad
  panel.beginSheetModal(for: pencere) { yanit in
    guard yanit == .OK, let url = panel.url, yaz(veri, url, pencere) else {
      sonuc(nil)
      return
    }
    sonuc(["yol": url.path, "ad": url.lastPathComponent])
  }
}

private func yaz(_ veri: Data, _ url: URL, _ pencere: NSWindow?) -> Bool {
  do {
    try veri.write(to: url, options: .atomic)
    return true
  } catch {
    hatayiGoster(error, pencere)
    return false
  }
}

/// Dosya açılamadı ya da yazılamadı: nedenini işletim sistemi söyler.
private func hatayiGoster(_ hata: Error, _ pencere: NSWindow?) {
  DispatchQueue.main.async {
    guard let pencere else { return }
    NSAlert(error: hata).beginSheetModal(for: pencere)
  }
}
