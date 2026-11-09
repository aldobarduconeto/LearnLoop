# Supply NuGet to native plugins without requiring a machine-wide installation.
# An explicitly configured or installed executable takes precedence.
if(NUGET AND EXISTS "${NUGET}")
  return()
endif()
find_program(LEARNLOOP_NUGET_EXECUTABLE NAMES nuget.exe nuget
  HINTS "${PROJECT_SOURCE_DIR}/../build/windows/tools")
if(LEARNLOOP_NUGET_EXECUTABLE)
  set(NUGET "${LEARNLOOP_NUGET_EXECUTABLE}" CACHE FILEPATH "NuGet CLI for native plugins" FORCE)
  return()
endif()

set(_nuget_version "6.14.0")
set(_nuget_sha256 "92dbed160ddee0f64b901e907439e021211b428e57c089ecc12fc38dcc4bd9a5")
set(_nuget_dir "${CMAKE_BINARY_DIR}/tools")
set(_nuget_exe "${_nuget_dir}/nuget.exe")
file(MAKE_DIRECTORY "${_nuget_dir}")
if(EXISTS "${_nuget_exe}")
  file(SHA256 "${_nuget_exe}" _nuget_actual_sha256)
  if(NOT _nuget_actual_sha256 STREQUAL _nuget_sha256)
    message(FATAL_ERROR "Cached NuGet checksum mismatch: ${_nuget_exe}. Supply a trusted installation with -DNUGET=<path-to-nuget.exe>.")
  endif()
else()
  message(STATUS "Preparing NuGet ${_nuget_version} for Windows native dependencies")
  file(DOWNLOAD
    "https://dist.nuget.org/win-x86-commandline/v${_nuget_version}/nuget.exe"
    "${_nuget_exe}.download"
    STATUS _nuget_download_status
    TIMEOUT 120
    TLS_VERIFY ON
  )
  list(GET _nuget_download_status 0 _nuget_download_code)
  list(GET _nuget_download_status 1 _nuget_download_message)
  if(NOT _nuget_download_code EQUAL 0)
    message(FATAL_ERROR "Could not download NuGet: ${_nuget_download_message}. Install NuGet CLI from https://dist.nuget.org/ and add it to PATH, then retry the build.")
  endif()
  file(SHA256 "${_nuget_exe}.download" _nuget_actual_sha256)
  if(NOT _nuget_actual_sha256 STREQUAL _nuget_sha256)
    message(FATAL_ERROR "Downloaded NuGet checksum mismatch; the executable will not be used.")
  endif()
  file(RENAME "${_nuget_exe}.download" "${_nuget_exe}")
endif()
set(NUGET "${_nuget_exe}" CACHE FILEPATH "NuGet CLI for native plugins" FORCE)
