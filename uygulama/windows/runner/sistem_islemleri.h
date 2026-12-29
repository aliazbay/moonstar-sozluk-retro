#ifndef RUNNER_SISTEM_ISLEMLERI_H_
#define RUNNER_SISTEM_ISLEMLERI_H_

#include <windows.h>

#include <cstdint>
#include <optional>
#include <string>
#include <vector>

// Dart tarafının işletim sisteminden istedikleri. Mac'teki karşılıkları:
// macos/Runner/MainFlutterWindow.swift.

struct SecilenDosya {
  std::wstring yol;
  std::wstring ad;
};

// Dosya seçme pencereleri. Vazgeçilirse boş döner.
std::optional<SecilenDosya> AcilacakDosyayiSor(HWND sahip);
std::optional<SecilenDosya> YazilacakDosyayiSor(HWND sahip,
                                                const std::wstring& ad);

// Okunamaz ya da yazılamazsa nedenini Windows'un kendi sözleriyle gösterir.
std::optional<std::vector<uint8_t>> DosyaOku(HWND sahip,
                                             const std::wstring& yol);
bool DosyaYaz(HWND sahip, const std::wstring& yol,
              const std::vector<uint8_t>& veri);

// Flutter'ın yazabileceği kurulu yazı tipleri.
std::vector<std::string> KuruluFontlar();

// WAV çalar. Orijinaldeki gibi yeni ses öncekini keser.
void SesCal(std::vector<uint8_t> wav);
void SesiKes();

// https ve mailto dışındaki adresleri açmaz.
bool AdresAcilabilir(const std::string& adres);
void AdresAc(HWND sahip, const std::string& adres);

#endif  // RUNNER_SISTEM_ISLEMLERI_H_
