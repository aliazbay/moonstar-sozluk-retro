#include <flutter/dart_project.h>
#include <windows.h>

#include "pencere_yoneticisi.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Program zaten açıksa ikincisi açılmaz, açık olan öne gelir. İkisi birden
  // çalışsa kullanıcı sözlüğüne yazdıkları birbirini silerdi.
  ::CreateMutexW(nullptr, FALSE, L"Local\\MoonStarRetro");
  if (::GetLastError() == ERROR_ALREADY_EXISTS) {
    if (HWND acik = ::FindWindowW(kPencereSinifi, kAnaPencereBasligi)) {
      if (::IsIconic(acik)) {
        ::ShowWindow(acik, SW_RESTORE);
      }
      ::SetForegroundWindow(acik);
      return EXIT_SUCCESS;
    }
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  {
    PencereYoneticisi yonetici{flutter::DartProject(L"data")};
    if (!yonetici.AnaPencereyiAc()) {
      return EXIT_FAILURE;
    }

    ::MSG msg;
    while (::GetMessage(&msg, nullptr, 0, 0)) {
      ::TranslateMessage(&msg);
      ::DispatchMessage(&msg);
    }
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
