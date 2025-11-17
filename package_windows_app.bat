@echo off
echo ============================================================
echo VoidLoop - Windows App Packager
echo ============================================================
echo.

echo Building Windows release...
flutter build windows --release

if %errorlevel% neq 0 (
    echo.
    echo ❌ Build failed!
    pause
    exit /b 1
)

echo.
echo ✅ Build successful!
echo.

set BUILD_DIR=build\windows\x64\runner\Release
set PACKAGE_DIR=VoidLoop-Windows

echo Creating package directory...
if exist %PACKAGE_DIR% rmdir /s /q %PACKAGE_DIR%
mkdir %PACKAGE_DIR%

echo.
echo Copying files...
xcopy /E /I /Y %BUILD_DIR%\* %PACKAGE_DIR%\

echo.
echo ✅ Package created successfully!
echo.
echo 📁 Location: %PACKAGE_DIR%
echo 📦 Contents:
dir %PACKAGE_DIR%

echo.
echo ============================================================
echo You can now:
echo   1. Run: %PACKAGE_DIR%\voidloop.exe
echo   2. Zip the folder and distribute it
echo   3. Create an installer (optional)
echo ============================================================
echo.

set /p RUN="Would you like to run the app now? (Y/N): "
if /i "%RUN%"=="Y" (
    echo.
    echo Starting VoidLoop...
    start "" "%PACKAGE_DIR%\voidloop.exe"
)

pause
