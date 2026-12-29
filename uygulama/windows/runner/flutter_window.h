#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>

#include <functional>
#include <memory>
#include <optional>

#include "win32_window.h"

// Programın bir penceresi; içinde kendi Flutter motoru çalışır.
class FlutterWindow : public Win32Window {
 public:
  // Pencereye gelen iletiyi Flutter'dan önce görür; yanıt verirse ileti orada
  // biter.
  using MesajKancasi =
      std::function<std::optional<LRESULT>(UINT, WPARAM, LPARAM)>;

  FlutterWindow(const flutter::DartProject& project, MesajKancasi kanca);
  virtual ~FlutterWindow();

  flutter::FlutterEngine* engine() const {
    return flutter_controller_ ? flutter_controller_->engine() : nullptr;
  }

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  MesajKancasi kanca_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
