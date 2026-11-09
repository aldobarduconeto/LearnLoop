@ECHO off
SETLOCAL
CD /D "%PROJECT_DIR%"
SET TARGET_PLATFORM=%1
SET CONFIG_NAME=%2
SET BUILD_MODE=release
IF /I "%CONFIG_NAME%"=="Debug" SET BUILD_MODE=debug
IF /I "%CONFIG_NAME%"=="Profile" SET BUILD_MODE=profile
IF /I "%CONFIG_NAME%"=="Release" SET BUILD_MODE=release
IF "%FLUTTER_TARGET%"=="" SET FLUTTER_TARGET=lib\main.dart
IF "%TRACK_WIDGET_CREATION%"=="" SET TRACK_WIDGET_CREATION=true
IF "%TREE_SHAKE_ICONS%"=="" SET TREE_SHAKE_ICONS=true
IF "%DART_OBFUSCATION%"=="" SET DART_OBFUSCATION=false

SET DART_EXE=%FLUTTER_ROOT%\bin\cache\dart-sdk\bin\dart.exe
SET SNAPSHOT_PATH=%FLUTTER_ROOT%\bin\cache\flutter_tools.snapshot
SET PACKAGES_PATH=%FLUTTER_ROOT%\packages\flutter_tools\.dart_tool\package_config.json

"%DART_EXE%" --packages="%PACKAGES_PATH%" "%SNAPSHOT_PATH%" assemble --no-version-check --output=build -dTargetPlatform=%TARGET_PLATFORM% -dTrackWidgetCreation=%TRACK_WIDGET_CREATION% -dBuildMode=%BUILD_MODE% -dTargetFile=%FLUTTER_TARGET% -dTreeShakeIcons=%TREE_SHAKE_ICONS% -dDartObfuscation=%DART_OBFUSCATION% --DartDefines=%DART_DEFINES% %BUILD_MODE%_bundle_%TARGET_PLATFORM%_assets
EXIT /B %ERRORLEVEL%
