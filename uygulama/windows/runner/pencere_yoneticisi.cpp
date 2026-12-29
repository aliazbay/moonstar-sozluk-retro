#include "pencere_yoneticisi.h"

#include <flutter/method_result_functions.h>
#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>

#include <algorithm>
#include <cmath>
#include <utility>

#include "sistem_islemleri.h"
#include "utils.h"

namespace {

constexpr char kAna[] = "ana";
// Türkçe Denetim editörü; kaydedilmemiş metni olabilir.
constexpr char kEditor[] = "turkce-denetim";

constexpr UINT kIsVar = WM_APP + 1;

using flutter::EncodableMap;
using flutter::EncodableValue;

// Orijinal resimler yalnız tam sayı katlarında büyütülür: içerik 2 kat çizildiği
// için Windows'un ölçeği yarımın katına indirilir (%125'te 1, %150'de 1,5).
// Dart'taki aynısı: lib/arayuz/tam_kat_olcek.dart.
double Olcek(UINT dpi) {
  return std::max(1.0, std::floor(dpi / 48.0) / 2);
}

template <typename T>
const T* Oku(const EncodableMap& harita, const char* anahtar) {
  const auto it = harita.find(EncodableValue(anahtar));
  return it == harita.end() ? nullptr : std::get_if<T>(&it->second);
}

LONG Piksel(double boy, double olcek) {
  return static_cast<LONG>(std::lround(boy * olcek));
}

// Verilen içeriğe başlık ve kenarlar eklenince pencerenin boyu.
SIZE CerceveBoyu(LONG en, LONG boy, DWORD stil, UINT dpi) {
  RECT r{0, 0, en, boy};
  ::AdjustWindowRectExForDpi(&r, stil, FALSE, 0, dpi);
  return SIZE{r.right - r.left, r.bottom - r.top};
}

// İçeriği (Dart'ın mantıksal pikseli) verilen pencerenin çerçeveyle boyu.
// [alan]'a sığmayan pencere önce bir alt tam kata iner; en küçüğü de sığmazsa
// oranı korunarak küçülür. İçerik de onunla küçülür (Dart'taki PencereZemini).
SIZE SigdirilmisBoy(double en, double boy, DWORD stil, UINT dpi,
                    const RECT& alan) {
  const SIZE kenar = CerceveBoyu(0, 0, stil, dpi);
  const double en_cok_en = alan.right - alan.left - kenar.cx;
  const double en_cok_boy = alan.bottom - alan.top - kenar.cy;
  double olcek = Olcek(dpi);
  while (olcek > 1 && (en * olcek > en_cok_en || boy * olcek > en_cok_boy)) {
    olcek -= 0.5;
  }
  olcek = std::min({olcek, en_cok_en / en, en_cok_boy / boy});
  return CerceveBoyu(static_cast<LONG>(en * olcek + 1e-6),
                     static_cast<LONG>(boy * olcek + 1e-6), stil, dpi);
}

RECT CalismaAlani(HMONITOR ekran) {
  MONITORINFO bilgi{};
  bilgi.cbSize = sizeof(bilgi);
  ::GetMonitorInfoW(ekran, &bilgi);
  return bilgi.rcWork;
}

// Pencere çalışma alanından taşmaz; sığmıyorsa sol üst köşesi görünür.
RECT Yerlestir(LONG x, LONG y, SIZE boy, const RECT& alan) {
  x = std::max(std::min(x, alan.right - boy.cx), alan.left);
  y = std::max(std::min(y, alan.bottom - boy.cy), alan.top);
  return RECT{x, y, x + boy.cx, y + boy.cy};
}

void OneGetir(HWND pencere) {
  if (::IsIconic(pencere)) {
    ::ShowWindow(pencere, SW_RESTORE);
  }
  ::SetForegroundWindow(pencere);
}

// "Bu Sürüm Hakkında" düğmesinin şeridi görünecekse ana pencere baştan o boyda
// açılır (lib/pencereler/ana_pencere.dart).
bool SeritGorunecek() {
  wchar_t klasor[MAX_PATH] = L"";
  const DWORD uzunluk = ::GetEnvironmentVariableW(L"APPDATA", klasor, MAX_PATH);
  if (uzunluk == 0 || uzunluk >= MAX_PATH) {
    return true;
  }
  const std::wstring dosya =
      std::wstring(klasor) + L"\\MoonStar Retro\\bu-surum-goruldu";
  return ::GetFileAttributesW(dosya.c_str()) == INVALID_FILE_ATTRIBUTES;
}

}  // namespace

DWORD PencereYoneticisi::Pencere::Stil() const {
  if (en_kucuk) {
    return WS_OVERLAPPEDWINDOW;
  }
  const DWORD sabit = WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU;
  return ad == kAna ? sabit | WS_MINIMIZEBOX : sabit;
}

PencereYoneticisi::PencereYoneticisi(const flutter::DartProject& proje)
    : proje_(proje) {
  WNDCLASSW sinif{};
  sinif.lpfnWndProc = IsIletisi;
  sinif.hInstance = ::GetModuleHandleW(nullptr);
  sinif.lpszClassName = L"MOONSTAR_RETRO_ISLER";
  ::RegisterClassW(&sinif);
  is_penceresi_ =
      ::CreateWindowExW(0, sinif.lpszClassName, L"", 0, 0, 0, 0, 0,
                        HWND_MESSAGE, nullptr, sinif.hInstance, nullptr);
  ::SetWindowLongPtrW(is_penceresi_, GWLP_USERDATA,
                      reinterpret_cast<LONG_PTR>(this));
}

PencereYoneticisi::~PencereYoneticisi() {
  SesiKes();
  ::DestroyWindow(is_penceresi_);
}

void PencereYoneticisi::Sonra(std::function<void()> is) {
  isler_.push_back(std::move(is));
  ::PostMessageW(is_penceresi_, kIsVar, 0, 0);
}

LRESULT CALLBACK PencereYoneticisi::IsIletisi(HWND pencere, UINT ileti,
                                              WPARAM wparam,
                                              LPARAM lparam) noexcept {
  auto* yonetici = reinterpret_cast<PencereYoneticisi*>(
      ::GetWindowLongPtrW(pencere, GWLP_USERDATA));
  if (ileti != kIsVar || !yonetici) {
    return ::DefWindowProcW(pencere, ileti, wparam, lparam);
  }
  if (!yonetici->isler_.empty()) {
    const auto is = std::move(yonetici->isler_.front());
    yonetici->isler_.pop_front();
    is();
  }
  return 0;
}

PencereYoneticisi::Pencere* PencereYoneticisi::Bul(
    const std::string& ad) const {
  for (const auto& p : pencereler_) {
    if (p->ad == ad) {
      return p.get();
    }
  }
  return nullptr;
}

PencereYoneticisi::Pencere* PencereYoneticisi::Bekleten(
    const std::string& ad) const {
  for (const auto& p : pencereler_) {
    if (p->bekleyen && p->acan == ad) {
      return p.get();
    }
  }
  return nullptr;
}

bool PencereYoneticisi::AnaPencereyiAc() {
  // 350x247 orijinal piksel, 2 kat (goruntuKatsayisi).
  auto ana = std::make_unique<Pencere>();
  ana->ad = kAna;
  ana->boyut = {350.0 * 2, (SeritGorunecek() ? 247.0 + 32 : 247.0) * 2};
  return Ac(std::move(ana), kAnaPencereBasligi);
}

bool PencereYoneticisi::Ac(std::unique_ptr<Pencere> yeni,
                           const std::wstring& baslik) {
  const Pencere* ana = Bul(kAna);
  const Pencere* acan = yeni->acan.empty() ? nullptr : Bul(yeni->acan);
  // Bekletilen pencerenin üstünde, yoksa ana pencerenin yanında açılır.
  const Pencere* yanindaki = acan ? acan : ana;
  const HMONITOR ekran =
      yanindaki
          ? ::MonitorFromWindow(yanindaki->Tutamac(), MONITOR_DEFAULTTONEAREST)
          : ::MonitorFromPoint(POINT{0, 0}, MONITOR_DEFAULTTOPRIMARY);
  const UINT dpi = FlutterDesktopGetDpiForMonitor(ekran);
  const RECT alan = CalismaAlani(ekran);
  const DWORD stil = yeni->Stil();

  SIZE boyut;
  if (yeni->en_kucuk) {
    // Boyutu değişebilenin eni ve boyu ayrı ayrı kısılır.
    boyut = CerceveBoyu(Piksel(yeni->boyut.en, Olcek(dpi)),
                        Piksel(yeni->boyut.boy, Olcek(dpi)), stil, dpi);
    boyut.cx = std::min(boyut.cx, alan.right - alan.left);
    boyut.cy = std::min(boyut.cy, alan.bottom - alan.top);
  } else {
    boyut = SigdirilmisBoy(yeni->boyut.en, yeni->boyut.boy, stil, dpi, alan);
  }

  RECT yer;
  if (!yanindaki) {
    yer = Yerlestir((alan.left + alan.right - boyut.cx) / 2,
                    (alan.top + alan.bottom - boyut.cy) / 2, boyut, alan);
  } else {
    RECT r{};
    ::GetWindowRect(yanindaki->Tutamac(), &r);
    yer = acan
              // Ortalı, açanın başlığı görünecek kadar aşağıda.
              ? Yerlestir((r.left + r.right - boyut.cx) / 2,
                          r.top + Piksel(60, Olcek(dpi)), boyut, alan)
              // Sağında, üstleri hizalı.
              : Yerlestir(r.right + Piksel(16, Olcek(dpi)), r.top, boyut, alan);
  }

  const std::string ad = yeni->ad;
  flutter::DartProject proje = proje_;
  proje.set_dart_entrypoint_arguments({ad});
  yeni->yerel = std::make_unique<FlutterWindow>(
      proje, [this, ad](UINT ileti, WPARAM wparam, LPARAM lparam) {
        return Ileti(ad, ileti, wparam, lparam);
      });
  // İletiler açılırken de gelir, pencere o yüzden önce listeye girer.
  Pencere* pencere = yeni.get();
  pencereler_.push_back(std::move(yeni));
  if (!pencere->yerel->Create(baslik, stil, yer,
                              acan ? acan->Tutamac() : nullptr)) {
    pencereler_.pop_back();
    return false;
  }

  auto* haberci = pencere->yerel->engine()->messenger();
  const auto* kodlama = &flutter::StandardMethodCodec::GetInstance();
  pencere->kanal =
      std::make_unique<Kanal>(haberci, "moonstar/pencere", kodlama);
  pencere->kanal->SetMethodCallHandler(
      [this, ad](const Cagri& cagri,
                 std::unique_ptr<flutter::MethodResult<Deger>> sonuc) {
        PencereCagrisi(ad, cagri, std::move(sonuc));
      });
  pencere->klavye =
      std::make_unique<Kanal>(haberci, "moonstar/klavye", kodlama);
  pencere->klavye->SetMethodCallHandler(
      [this, ad](const Cagri& cagri,
                 std::unique_ptr<flutter::MethodResult<Deger>> sonuc) {
        KlavyeCagrisi(ad, cagri, std::move(sonuc));
      });
  return true;
}

void PencereYoneticisi::AltPencereAc(std::unique_ptr<Pencere> yeni,
                                     const std::wstring& baslik) {
  const std::string ad = yeni->ad;
  const std::string acan = yeni->acan;
  const Sonuc bekleyen = std::move(yeni->bekleyen);
  yeni->bekleyen = nullptr;
  if (!acan.empty() && !Bul(acan)) {
    return;
  }
  if (Pencere* acik = Bul(ad)) {
    OneGetir(acik->Tutamac());
  } else if (!Ac(std::move(yeni), baslik)) {
    if (bekleyen) {
      bekleyen->Error("pencere", "Pencere açılamadı");
    }
    return;
  }
  if (bekleyen) {
    Beklet(Bul(ad), acan, bekleyen);
  }
}

void PencereYoneticisi::Beklet(Pencere* pencere, const std::string& acan,
                               Sonuc sonuc) {
  // İki pencere aynı anda aynı pencereyi bekleyemez.
  if (pencere->bekleyen) {
    sonuc->Success();
    return;
  }
  pencere->acan = acan;
  pencere->bekleyen = std::move(sonuc);
  const HWND sahip = Bul(acan)->Tutamac();
  ::SetWindowLongPtrW(pencere->Tutamac(), GWLP_HWNDPARENT,
                      reinterpret_cast<LONG_PTR>(sahip));
  ::EnableWindow(sahip, FALSE);
}

void PencereYoneticisi::Kapat(const std::string& ad) {
  Pencere* pencere = Bul(ad);
  if (!pencere) {
    return;
  }
  while (const Pencere* ustteki = Bekleten(ad)) {
    Kapat(std::string(ustteki->ad));
  }
  if (ad == kAna) {
    // Açık alt pencere kalmaz.
    while (pencereler_.size() > 1) {
      Kapat(std::string(pencereler_.back()->ad));
    }
  }

  // Açan, bu pencere yok olmadan açılır; yoksa Windows başka programı öne alır.
  const Sonuc bekleyen = std::move(pencere->bekleyen);
  pencere->bekleyen = nullptr;
  HWND acan = nullptr;
  if (bekleyen) {
    if (const Pencere* p = Bul(pencere->acan)) {
      acan = p->Tutamac();
      ::EnableWindow(acan, TRUE);
    }
  }

  pencere->kanal->SetMethodCallHandler(nullptr);
  pencere->klavye->SetMethodCallHandler(nullptr);
  ::DestroyWindow(pencere->Tutamac());
  pencereler_.erase(
      std::find_if(pencereler_.begin(), pencereler_.end(),
                   [pencere](const auto& p) { return p.get() == pencere; }));

  if (acan) {
    ::SetForegroundWindow(acan);
    bekleyen->Success();
  }
  if (ad == kAna) {
    ::PostQuitMessage(0);
  }
}

void PencereYoneticisi::KapatmaIstendi(const std::string& ad) {
  const Pencere* pencere = Bul(ad);
  if (!pencere) {
    return;
  }
  const Pencere* editor = Bul(kEditor);
  // Ana pencereyi kapatmak editörü de kapatacağı için ikisinde de sorulur.
  const bool sorulacak = editor && (ad == kAna || ad == kEditor);

  for (const Pencere* p : {pencere, sorulacak ? editor : pencere}) {
    if (const Pencere* ustteki = Bekleten(p->ad)) {
      OneGetir(ustteki->Tutamac());
      return;
    }
  }
  if (const Pencere* sahip = Bul(dosya_sahibi_);
      sahip && (sahip == pencere || ad == kAna)) {
    OneGetir(::GetLastActivePopup(sahip->Tutamac()));
    return;
  }

  const auto kapat = [this, ad] { Sonra([this, ad] { Kapat(ad); }); };
  if (sorulacak) {
    EditoreSor(kapat);
  } else {
    kapat();
  }
}

// Editör, metni kaydedilmemişse kullanıcıya sorar; kapanabiliyorsa [kapansin]
// çağrılır.
void PencereYoneticisi::EditoreSor(std::function<void()> kapansin) {
  const Pencere* editor = Bul(kEditor);
  OneGetir(editor->Tutamac());
  editor->kanal->InvokeMethod(
      "kapatmaIstegi", nullptr,
      std::make_unique<flutter::MethodResultFunctions<Deger>>(
          [kapansin](const Deger* yanit) {
            const bool* izin = yanit ? std::get_if<bool>(yanit) : nullptr;
            if (!izin || *izin) {
              kapansin();
            }
          },
          // Editör henüz yüklenmemiş, soracak bir şey yok.
          [kapansin](const std::string&, const std::string&, const Deger*) {
            kapansin();
          },
          kapansin));
}

void PencereYoneticisi::Boyutla(const std::string& ad, Boyut boyut) {
  Pencere* pencere = Bul(ad);
  if (!pencere) {
    return;
  }
  const HWND tutamac = pencere->Tutamac();
  const UINT dpi = ::GetDpiForWindow(tutamac);
  const SIZE yeni = SigdirilmisBoy(
      boyut.en, boyut.boy, pencere->Stil(), dpi,
      CalismaAlani(::MonitorFromWindow(tutamac, MONITOR_DEFAULTTONEAREST)));
  pencere->boyut = boyut;
  RECT eski{};
  ::GetWindowRect(tutamac, &eski);
  if (eski.right - eski.left == yeni.cx && eski.bottom - eski.top == yeni.cy) {
    return;
  }
  ::SetWindowPos(tutamac, nullptr, 0, 0, yeni.cx, yeni.cy,
                 SWP_NOMOVE | SWP_NOZORDER | SWP_NOACTIVATE);
}

std::optional<LRESULT> PencereYoneticisi::Ileti(const std::string& ad,
                                                UINT ileti, WPARAM wparam,
                                                LPARAM lparam) {
  switch (ileti) {
    case WM_CLOSE:
      KapatmaIstendi(ad);
      return 0;

    case WM_QUERYENDSESSION:
      // Bilgisayar kapanırken de editördeki metin sorulur.
      if (!Bul(kEditor)) {
        return std::nullopt;
      }
      Sonra([this] { KapatmaIstendi(kAna); });
      return FALSE;

    case WM_GETMINMAXINFO: {
      const Pencere* pencere = Bul(ad);
      if (!pencere || !pencere->en_kucuk || !pencere->Tutamac()) {
        return std::nullopt;
      }
      const UINT dpi = ::GetDpiForWindow(pencere->Tutamac());
      const SIZE en_az =
          CerceveBoyu(Piksel(pencere->en_kucuk->en, Olcek(dpi)),
                      Piksel(pencere->en_kucuk->boy, Olcek(dpi)),
                      pencere->Stil(), dpi);
      auto* bilgi = reinterpret_cast<MINMAXINFO*>(lparam);
      bilgi->ptMinTrackSize = POINT{en_az.cx, en_az.cy};
      return 0;
    }

    case WM_GETDPISCALEDSIZE: {
      // Ölçeği başka bir ekrana taşınan sabit boyutlu pencere.
      const Pencere* pencere = Bul(ad);
      if (!pencere || pencere->en_kucuk) {
        return std::nullopt;
      }
      *reinterpret_cast<SIZE*>(lparam) = SigdirilmisBoy(
          pencere->boyut.en, pencere->boyut.boy, pencere->Stil(),
          static_cast<UINT>(wparam),
          CalismaAlani(::MonitorFromWindow(pencere->Tutamac(),
                                           MONITOR_DEFAULTTONEAREST)));
      return TRUE;
    }
  }
  return std::nullopt;
}

void PencereYoneticisi::DosyaIslemi(const std::string& ad,
                                    std::function<void(HWND)> islem) {
  Sonra([this, ad, islem = std::move(islem)] {
    const Pencere* pencere = Bul(ad);
    if (!pencere) {
      return;
    }
    dosya_sahibi_ = ad;
    islem(pencere->Tutamac());
    dosya_sahibi_.clear();
  });
}

void PencereYoneticisi::PencereCagrisi(const std::string& ad,
                                       const Cagri& cagri, Sonuc sonuc) {
  const std::string& is = cagri.method_name();
  const Deger* veri = cagri.arguments();
  const auto* metin = veri ? std::get_if<std::string>(veri) : nullptr;
  const auto* baytlar =
      veri ? std::get_if<std::vector<uint8_t>>(veri) : nullptr;
  static const EncodableMap bos;
  const auto* harita = veri ? std::get_if<EncodableMap>(veri) : nullptr;
  const EncodableMap& p = harita ? *harita : bos;
  const auto eksik = [&sonuc] {
    sonuc->Error("parametre", "Eksik ya da geçersiz bilgi");
  };

  if (is == "ac") {
    const auto* yeni_ad = Oku<std::string>(p, "ad");
    const auto* baslik = Oku<std::string>(p, "baslik");
    const auto* en = Oku<double>(p, "en");
    const auto* boy = Oku<double>(p, "boy");
    const auto* bekle = Oku<bool>(p, "bekle");
    const auto* en_az_en = Oku<double>(p, "enAzEn");
    const auto* en_az_boy = Oku<double>(p, "enAzBoy");
    if (!yeni_ad || !baslik || !en || !boy) {
      return eksik();
    }
    // std::function kopyalanabilir olmalı.
    auto yeni = std::make_shared<std::unique_ptr<Pencere>>(
        std::make_unique<Pencere>());
    (*yeni)->ad = *yeni_ad;
    (*yeni)->boyut = {*en, *boy};
    if (en_az_en && en_az_boy) {
      (*yeni)->en_kucuk = Boyut{*en_az_en, *en_az_boy};
    }
    if (bekle && *bekle) {
      (*yeni)->acan = ad;
      (*yeni)->bekleyen = sonuc;
    } else {
      sonuc->Success();
    }
    Sonra([this, yeni, b = Utf16FromUtf8(*baslik)] {
      AltPencereAc(std::move(*yeni), b);
    });
  } else if (is == "baslik") {
    if (!metin) {
      return eksik();
    }
    if (const Pencere* pencere = Bul(ad)) {
      ::SetWindowTextW(pencere->Tutamac(), Utf16FromUtf8(*metin).c_str());
    }
    sonuc->Success();
  } else if (is == "boyut") {
    const auto* en = Oku<double>(p, "en");
    const auto* boy = Oku<double>(p, "boy");
    if (!en || !boy) {
      return eksik();
    }
    sonuc->Success();
    Sonra([this, ad, boyut = Boyut{*en, *boy}] { Boyutla(ad, boyut); });
  } else if (is == "kapat") {
    // Dart kapatmaya karar vermiş, yeniden sorulmaz.
    sonuc->Success();
    Sonra([this, ad] { Kapat(ad); });
  } else if (is == "ses") {
    if (!baytlar) {
      return eksik();
    }
    SesCal(*baytlar);
    sonuc->Success();
  } else if (is == "dosyaAc") {
    DosyaIslemi(ad, [sonuc](HWND sahip) {
      const auto dosya = AcilacakDosyayiSor(sahip);
      const auto icerik = dosya ? DosyaOku(sahip, dosya->yol) : std::nullopt;
      if (!icerik) {
        sonuc->Success();
        return;
      }
      sonuc->Success(Deger(EncodableMap{
          {Deger("yol"), Deger(Utf8FromUtf16(dosya->yol.c_str()))},
          {Deger("ad"), Deger(Utf8FromUtf16(dosya->ad.c_str()))},
          {Deger("veri"), Deger(*icerik)},
      }));
    });
  } else if (is == "dosyaFarkliYaz") {
    const auto* dosya_adi = Oku<std::string>(p, "ad");
    const auto* icerik = Oku<std::vector<uint8_t>>(p, "veri");
    if (!dosya_adi || !icerik) {
      return eksik();
    }
    DosyaIslemi(ad, [sonuc, a = Utf16FromUtf8(*dosya_adi),
                     v = *icerik](HWND sahip) {
      const auto dosya = YazilacakDosyayiSor(sahip, a);
      if (!dosya || !DosyaYaz(sahip, dosya->yol, v)) {
        sonuc->Success();
        return;
      }
      sonuc->Success(Deger(EncodableMap{
          {Deger("yol"), Deger(Utf8FromUtf16(dosya->yol.c_str()))},
          {Deger("ad"), Deger(Utf8FromUtf16(dosya->ad.c_str()))},
      }));
    });
  } else if (is == "dosyaYaz") {
    const auto* yol = Oku<std::string>(p, "yol");
    const auto* icerik = Oku<std::vector<uint8_t>>(p, "veri");
    if (!yol || !icerik) {
      return eksik();
    }
    DosyaIslemi(ad, [sonuc, y = Utf16FromUtf8(*yol), v = *icerik](HWND sahip) {
      sonuc->Success(Deger(DosyaYaz(sahip, y, v)));
    });
  } else if (is == "fontlar") {
    flutter::EncodableList adlar;
    for (const std::string& font : KuruluFontlar()) {
      adlar.push_back(Deger(font));
    }
    sonuc->Success(Deger(adlar));
  } else if (is == "tarayicidaAc") {
    if (!metin || !AdresAcilabilir(*metin)) {
      return eksik();
    }
    sonuc->Success();
    Sonra([this, ad, adres = *metin] {
      const Pencere* pencere = Bul(ad);
      AdresAc(pencere ? pencere->Tutamac() : nullptr, adres);
    });
  } else if (is == "sakla") {
    const auto* anahtar = Oku<std::string>(p, "anahtar");
    const auto deger = p.find(Deger("deger"));
    const auto sayi = deger == p.end() ? std::optional<int64_t>()
                                       : deger->second.TryGetLongValue();
    if (!anahtar || !sayi) {
      return eksik();
    }
    saklananlar_[*anahtar] = *sayi;
    sonuc->Success();
  } else if (is == "oku") {
    const auto it = metin ? saklananlar_.find(*metin) : saklananlar_.end();
    sonuc->Success(it == saklananlar_.end() ? Deger() : Deger(it->second));
  } else {
    sonuc->NotImplemented();
  }
}

void PencereYoneticisi::KlavyeCagrisi(const std::string& ad,
                                      const Cagri& cagri, Sonuc sonuc) {
  const std::string& is = cagri.method_name();
  if (is == "yay") {
    // Bir pencerede değişen klavye ayarı öbürlerine de gider.
    son_klavye_ = cagri.arguments() ? *cagri.arguments() : Deger();
    sonuc->Success();
    Sonra([this, ad, ayar = son_klavye_] {
      for (const auto& p : pencereler_) {
        if (p->ad != ad) {
          p->klavye->InvokeMethod("degisti", std::make_unique<Deger>(ayar));
        }
      }
    });
  } else if (is == "son") {
    sonuc->Success(son_klavye_);
  } else if (is == "isoMac") {
    sonuc->Success(Deger(false));
  } else {
    sonuc->NotImplemented();
  }
}
