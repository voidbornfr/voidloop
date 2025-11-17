@echo off
echo ============================================================
echo VoidLoop - Windows Icon Updater
echo ============================================================
echo.

REM Check if Python is installed
python --version >nul 2>&1
if %errorlevel% == 0 (
    echo Python found! Using Python script...
    echo.
    python convert_icon.py
) else (
    echo Python not found. Using PowerShell script...
    echo.
    powershell -ExecutionPolicy Bypass -File convert_icon.ps1
)

echo.
pause
