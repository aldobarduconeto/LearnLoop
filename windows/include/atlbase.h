#pragma once

#include <windows.h>
#include <string>

// Lightweight ATL CW2A compatibility header for builds where the optional
// Visual Studio ATL component is not installed.
namespace learnloop_atl_compat {
class CW2A {
 public:
  explicit CW2A(LPCWSTR wstr, UINT codePage = CP_UTF8) {
    if (wstr == nullptr || *wstr == L'\0') {
      return;
    }
    const int size = WideCharToMultiByte(
        codePage, 0, wstr, -1, nullptr, 0, nullptr, nullptr);
    if (size > 1) {
      buffer_.resize(static_cast<size_t>(size - 1));
      WideCharToMultiByte(
          codePage, 0, wstr, -1, buffer_.data(), size, nullptr, nullptr);
    }
  }

  operator const char*() const noexcept { return buffer_.c_str(); }

 private:
  std::string buffer_;
};
}  // namespace learnloop_atl_compat

using learnloop_atl_compat::CW2A;
