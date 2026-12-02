#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter_windows.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

namespace {

// Kanvas cermin 1080 x 1920 potret (Spesifikasi UI v1). Bila area kerja monitor utama lebih
// kecil, jendela dikecilkan dengan rasio 9:16 yang sama; isi Flutter diskalakan FittedBox,
// jadi tata letak tidak berubah. Ukuran dikembalikan dalam piksel logis (Win32Window::Create
// mengalikannya dengan skala DPI monitor).
constexpr int kLebarKanvas = 1080;
constexpr int kTinggiKanvas = 1920;
// Cadangan untuk bilah judul dan bingkai jendela, dalam piksel logis.
constexpr int kCadanganBingkai = 48;

Win32Window::Size UkuranJendelaPotret() {
  RECT kerja{};
  if (!::SystemParametersInfoW(SPI_GETWORKAREA, 0, &kerja, 0)) {
    return Win32Window::Size(kLebarKanvas / 2, kTinggiKanvas / 2);
  }
  HMONITOR monitor = ::MonitorFromPoint(POINT{0, 0}, MONITOR_DEFAULTTOPRIMARY);
  const double skala = FlutterDesktopGetDpiForMonitor(monitor) / 96.0;
  const int lebar_kerja = static_cast<int>((kerja.right - kerja.left) / skala);
  const int tinggi_kerja = static_cast<int>((kerja.bottom - kerja.top) / skala);
  int tinggi = std::min(kTinggiKanvas, tinggi_kerja - kCadanganBingkai);
  int lebar = tinggi * kLebarKanvas / kTinggiKanvas;
  if (lebar > lebar_kerja) {
    lebar = lebar_kerja;
    tinggi = lebar * kTinggiKanvas / kLebarKanvas;
  }
  return Win32Window::Size(std::max(lebar, 270), std::max(tinggi, 480));
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size = UkuranJendelaPotret();
  if (!window.Create(L"moodin_cermin", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
