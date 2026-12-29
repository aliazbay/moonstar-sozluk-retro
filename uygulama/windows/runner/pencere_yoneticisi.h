#ifndef RUNNER_PENCERE_YONETICISI_H_
#define RUNNER_PENCERE_YONETICISI_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <cstdint>
#include <deque>
#include <functional>
#include <map>
#include <memory>
#include <optional>
#include <string>
#include <vector>

#include "flutter_window.h"

// "Retro" eki bu sürüme ait (lib/pencereler/pencere_yonetimi.dart).
inline constexpr wchar_t kAnaPencereBasligi[] =
    L"MoonStar Türkçe Dil Kılavuzu Retro";

// Orijinaldeki gibi her pencere ayrıdır ve kendi Flutter motorunda çalışır.
// Mac'teki karşılığı: macos/Runner/MainFlutterWindow.swift.
class PencereYoneticisi {
 public:
  explicit PencereYoneticisi(const flutter::DartProject& proje);
  ~PencereYoneticisi();

  PencereYoneticisi(PencereYoneticisi const&) = delete;
  PencereYoneticisi& operator=(PencereYoneticisi const&) = delete;

  // Ana pencere kapanınca program da biter.
  bool AnaPencereyiAc();

 private:
  using Deger = flutter::EncodableValue;
  using Kanal = flutter::MethodChannel<Deger>;
  using Cagri = flutter::MethodCall<Deger>;
  using Sonuc = std::shared_ptr<flutter::MethodResult<Deger>>;

  // İçerik boyutu; Dart tarafının mantıksal pikseli.
  struct Boyut {
    double en;
    double boy;
  };

  struct Pencere {
    std::string ad;
    Boyut boyut;
    // Doluysa boyutu değişebilir, bundan küçük olamaz.
    std::optional<Boyut> en_kucuk;
    std::unique_ptr<FlutterWindow> yerel;
    std::unique_ptr<Kanal> kanal;
    std::unique_ptr<Kanal> klavye;

    // Doluysa o pencere bunun kapanmasını bekler.
    std::string acan;
    Sonuc bekleyen;

    HWND Tutamac() const { return yerel->GetHandle(); }
    DWORD Stil() const;
  };

  // Kapatılmış olabilecek pencereler hep adlarıyla aranır.
  Pencere* Bul(const std::string& ad) const;
  // [ad]'ın üstünde açılmış ve onu bekleten pencere.
  Pencere* Bekleten(const std::string& ad) const;

  bool Ac(std::unique_ptr<Pencere> yeni, const std::wstring& baslik);
  void AltPencereAc(std::unique_ptr<Pencere> yeni, const std::wstring& baslik);
  void Beklet(Pencere* pencere, const std::string& acan, Sonuc sonuc);
  void Kapat(const std::string& ad);
  void KapatmaIstendi(const std::string& ad);
  void EditoreSor(std::function<void()> kapansin);
  void Boyutla(const std::string& ad, Boyut boyut);

  std::optional<LRESULT> Ileti(const std::string& ad, UINT ileti,
                               WPARAM wparam, LPARAM lparam);
  void PencereCagrisi(const std::string& ad, const Cagri& cagri, Sonuc sonuc);
  void KlavyeCagrisi(const std::string& ad, const Cagri& cagri, Sonuc sonuc);

  // Dosya penceresi açıkken sahibi kapanamaz.
  void DosyaIslemi(const std::string& ad, std::function<void(HWND)> islem);

  // Motorlar aynı iş parçacığında çalışır: birinin çağrısı sürerken başka motor
  // açılamaz, kapanamaz, çağrılamaz. Bunlar çağrı bitince yapılır.
  void Sonra(std::function<void()> is);
  static LRESULT CALLBACK IsIletisi(HWND pencere, UINT ileti, WPARAM wparam,
                                    LPARAM lparam) noexcept;

  flutter::DartProject proje_;
  std::vector<std::unique_ptr<Pencere>> pencereler_;
  std::deque<std::function<void()>> isler_;
  HWND is_penceresi_ = nullptr;
  std::string dosya_sahibi_;

  // Program açık kaldıkça geçerli ayarlar (pencerelerin motorları ayrı).
  std::map<std::string, int64_t> saklananlar_;
  // Son klavye ayarı; yeni açılan pencere bununla başlar.
  Deger son_klavye_;
};

#endif  // RUNNER_PENCERE_YONETICISI_H_
