@echo off
rem Reads the shutter count of the connected Canon camera and keeps the window
rem open so the result can be read. Double-click it; see README.md first.
setlocal
cd /d "%~dp0"
title Open Shutter Count

if not exist "openshuttercount.exe" (
    echo openshuttercount.exe is missing from this folder. Unzip the whole
    echo download again, keeping every file together.
    goto :end
)
if not exist "libusb-1.0.dll" (
    echo libusb-1.0.dll is missing from this folder. Unzip the whole download
    echo again, keeping every file together.
    goto :end
)

echo Before reading, set up the camera:
echo.
echo   1. USB connection set to photo transfer:
echo        MENU ^> Setup (wrench) ^> Choose USB connection app ^>
echo        Photo Import/Remote Control
echo   2. Wi-Fi and Bluetooth off.
echo   3. A card in, and the camera switched on.
echo   4. Plugged straight into this PC with a data cable, not a hub.
echo   5. The WinUSB driver installed for the camera with Zadig (once only,
echo      see README.md).
echo   6. EOS Utility, Lightroom, Windows Photos and other camera apps closed.
echo.
set /p answer="Have you done all of that? (y/n) "
if /i not "%answer:~0,1%"=="y" (
    echo.
    echo Do those first, then double-click this again.
    goto :end
)

echo.
"%~dp0openshuttercount.exe" read
echo.

:end
pause
