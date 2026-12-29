#include "sistem_islemleri.h"

#include <dwrite.h>
#include <mmsystem.h>
#include <shellapi.h>
#include <shobjidl.h>
#include <wrl/client.h>

#include <algorithm>
#include <utility>

#include "utils.h"

using Microsoft::WRL::ComPtr;

namespace {

void HatayiGoster(HWND sahip, DWORD hata) {
  wchar_t* metin = nullptr;
  ::FormatMessageW(FORMAT_MESSAGE_ALLOCATE_BUFFER | FORMAT_MESSAGE_FROM_SYSTEM |
                       FORMAT_MESSAGE_IGNORE_INSERTS,
                   nullptr, hata, 0, reinterpret_cast<wchar_t*>(&metin), 0,
                   nullptr);
  wchar_t baslik[256] = L"";
  ::GetWindowTextW(sahip, baslik, 256);
  ::MessageBoxW(sahip, metin ? metin : L"", baslik, MB_OK | MB_ICONWARNING);
  ::LocalFree(metin);
}

std::optional<SecilenDosya> Sor(IFileDialog* pencere, HWND sahip) {
  FILEOPENDIALOGOPTIONS secenekler = 0;
  pencere->GetOptions(&secenekler);
  pencere->SetOptions(secenekler | FOS_FORCEFILESYSTEM);
  ComPtr<IShellItem> secilen;
  if (FAILED(pencere->Show(sahip)) || FAILED(pencere->GetResult(&secilen))) {
    return std::nullopt;
  }
  wchar_t* yol = nullptr;
  if (FAILED(secilen->GetDisplayName(SIGDN_FILESYSPATH, &yol))) {
    return std::nullopt;
  }
  SecilenDosya dosya{yol, yol};
  ::CoTaskMemFree(yol);
  dosya.ad.erase(0, dosya.ad.find_last_of(L'\\') + 1);
  return dosya;
}

// Çalan ses; Windows bittiğini söylemediği için yenisine kadar tutulur.
std::vector<uint8_t> calan_ses;

}  // namespace

std::optional<SecilenDosya> AcilacakDosyayiSor(HWND sahip) {
  ComPtr<IFileOpenDialog> pencere;
  if (FAILED(::CoCreateInstance(CLSID_FileOpenDialog, nullptr,
                                CLSCTX_INPROC_SERVER,
                                IID_PPV_ARGS(&pencere)))) {
    return std::nullopt;
  }
  return Sor(pencere.Get(), sahip);
}

std::optional<SecilenDosya> YazilacakDosyayiSor(HWND sahip,
                                                const std::wstring& ad) {
  ComPtr<IFileSaveDialog> pencere;
  if (FAILED(::CoCreateInstance(CLSID_FileSaveDialog, nullptr,
                                CLSCTX_INPROC_SERVER,
                                IID_PPV_ARGS(&pencere)))) {
    return std::nullopt;
  }
  pencere->SetFileName(ad.c_str());
  // Uzantı yazılmazsa eklenir; Windows uzantısız dosyayı neyle açacağını bilmez.
  pencere->SetDefaultExtension(L"txt");
  return Sor(pencere.Get(), sahip);
}

std::optional<std::vector<uint8_t>> DosyaOku(HWND sahip,
                                             const std::wstring& yol) {
  HANDLE dosya =
      ::CreateFileW(yol.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr,
                    OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (dosya == INVALID_HANDLE_VALUE) {
    HatayiGoster(sahip, ::GetLastError());
    return std::nullopt;
  }
  LARGE_INTEGER boy{};
  DWORD hata = ERROR_SUCCESS;
  std::vector<uint8_t> veri;
  if (!::GetFileSizeEx(dosya, &boy)) {
    hata = ::GetLastError();
  } else if (boy.HighPart != 0) {
    hata = ERROR_FILE_TOO_LARGE;
  } else {
    veri.resize(boy.LowPart);
    DWORD okunan = 0;
    if (!::ReadFile(dosya, veri.data(), boy.LowPart, &okunan, nullptr)) {
      hata = ::GetLastError();
    }
    veri.resize(okunan);
  }
  ::CloseHandle(dosya);
  if (hata != ERROR_SUCCESS) {
    HatayiGoster(sahip, hata);
    return std::nullopt;
  }
  return veri;
}

bool DosyaYaz(HWND sahip, const std::wstring& yol,
              const std::vector<uint8_t>& veri) {
  // Yarıda kesilirse eski dosya bozulmasın: önce yanına yazılır, sonra yerine
  // konur.
  const std::wstring klasor = yol.substr(0, yol.find_last_of(L"\\/") + 1);
  wchar_t gecici[MAX_PATH] = L"";
  if (::GetTempFileNameW(klasor.c_str(), L"MTU", 0, gecici) == 0) {
    HatayiGoster(sahip, ::GetLastError());
    return false;
  }
  DWORD hata = ERROR_SUCCESS;
  HANDLE dosya = ::CreateFileW(gecici, GENERIC_WRITE, 0, nullptr,
                               CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (dosya == INVALID_HANDLE_VALUE) {
    hata = ::GetLastError();
  } else {
    DWORD yazilan = 0;
    if (!::WriteFile(dosya, veri.data(), static_cast<DWORD>(veri.size()),
                     &yazilan, nullptr) ||
        !::FlushFileBuffers(dosya)) {
      hata = ::GetLastError();
    }
    ::CloseHandle(dosya);
  }
  if (hata == ERROR_SUCCESS) {
    // ReplaceFile eski dosyanın izinlerini korur; dosya yoksa ya da diski bunu
    // bilmiyorsa çalışmaz.
    if (!::ReplaceFileW(yol.c_str(), gecici, nullptr, 0, nullptr, nullptr) &&
        !::MoveFileExW(gecici, yol.c_str(),
                       MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)) {
      hata = ::GetLastError();
    }
  }
  if (hata != ERROR_SUCCESS) {
    ::DeleteFileW(gecici);
    HatayiGoster(sahip, hata);
    return false;
  }
  return true;
}

std::vector<std::string> KuruluFontlar() {
  // Flutter yazı tiplerini DirectWrite'tan adıyla arar; adlar da oradan alınır.
  std::vector<std::string> adlar;
  ComPtr<IDWriteFactory> fabrika;
  ComPtr<IDWriteFontCollection> koleksiyon;
  if (FAILED(::DWriteCreateFactory(
          DWRITE_FACTORY_TYPE_SHARED, __uuidof(IDWriteFactory),
          reinterpret_cast<IUnknown**>(fabrika.GetAddressOf()))) ||
      FAILED(fabrika->GetSystemFontCollection(&koleksiyon))) {
    return adlar;
  }
  for (UINT32 i = 0; i < koleksiyon->GetFontFamilyCount(); i++) {
    ComPtr<IDWriteFontFamily> aile;
    ComPtr<IDWriteLocalizedStrings> ad;
    if (FAILED(koleksiyon->GetFontFamily(i, &aile)) ||
        FAILED(aile->GetFamilyNames(&ad))) {
      continue;
    }
    UINT32 sira = 0;
    BOOL var = FALSE;
    if (FAILED(ad->FindLocaleName(L"en-us", &sira, &var)) || !var) {
      sira = 0;
    }
    UINT32 uzunluk = 0;
    if (FAILED(ad->GetStringLength(sira, &uzunluk))) {
      continue;
    }
    std::wstring metin(uzunluk + 1, L'\0');
    if (FAILED(ad->GetString(sira, metin.data(), uzunluk + 1))) {
      continue;
    }
    adlar.push_back(Utf8FromUtf16(metin.c_str()));
  }
  std::sort(adlar.begin(), adlar.end());
  return adlar;
}

void SesCal(std::vector<uint8_t> wav) {
  SesiKes();
  calan_ses = std::move(wav);
  ::PlaySoundW(reinterpret_cast<const wchar_t*>(calan_ses.data()), nullptr,
               SND_MEMORY | SND_ASYNC | SND_NODEFAULT);
}

void SesiKes() {
  ::PlaySoundW(nullptr, nullptr, 0);
}

bool AdresAcilabilir(const std::string& adres) {
  return adres.rfind("https://", 0) == 0 || adres.rfind("mailto:", 0) == 0;
}

void AdresAc(HWND sahip, const std::string& adres) {
  if (AdresAcilabilir(adres)) {
    ::ShellExecuteW(sahip, L"open", Utf16FromUtf8(adres).c_str(), nullptr,
                    nullptr, SW_SHOWNORMAL);
  }
}
