@echo off
setlocal
cd /d "%~dp0"

set "MODE=--onedir"
set "OUT_DESC=windows\dist\KStage-Windows\KStage-Windows.exe (fast launch, zero TEMP extraction)"
if /I "%~1"=="onefile" (
  set "MODE=--onefile"
  set "OUT_DESC=windows\dist\KStage-Windows.exe (single-file)"
)

echo ==> Installing KStage Windows dependencies...
python -m pip install --upgrade pip
python -m pip install -r requirements.txt pyinstaller

echo ==> Building KStage-Windows (%MODE%)...
pyinstaller ^
  --noconfirm ^
  --clean ^
  %MODE% ^
  --windowed ^
  --name KStage-Windows ^
  --icon "assets\kstage.ico" ^
  --add-data "pets_catalog.json;." ^
  --add-data "assets\kstage.ico;assets" ^
  --add-data "assets\kstage.png;assets" ^
  --collect-all winrt ^
  --exclude-module PyQt6.QtWebEngineCore ^
  --exclude-module PyQt6.QtWebEngineWidgets ^
  --exclude-module PyQt6.QtWebEngineQuick ^
  --exclude-module PyQt6.QtQml ^
  --exclude-module PyQt6.QtQuick ^
  --exclude-module PyQt6.QtQuickWidgets ^
  --exclude-module PyQt6.QtQuick3D ^
  --exclude-module PyQt6.QtDesigner ^
  --exclude-module PyQt6.QtHelp ^
  --exclude-module PyQt6.QtSql ^
  --exclude-module PyQt6.QtTest ^
  --exclude-module PyQt6.QtPdf ^
  --exclude-module PyQt6.QtPdfWidgets ^
  --exclude-module PyQt6.QtBluetooth ^
  --exclude-module PyQt6.QtNfc ^
  --exclude-module PyQt6.QtPositioning ^
  --exclude-module PyQt6.QtSensors ^
  --exclude-module PyQt6.QtSerialPort ^
  --exclude-module PyQt6.QtRemoteObjects ^
  --exclude-module PyQt6.QtTextToSpeech ^
  --exclude-module PyQt6.QtWebSockets ^
  --exclude-module PyQt6.QtXml ^
  --exclude-module PyQt6.QtPrintSupport ^
  --exclude-module tkinter ^
  --exclude-module unittest ^
  --exclude-module pydoc ^
  --exclude-module doctest ^
  main.py

echo.
echo [OK] Build complete: %OUT_DESC%
echo Tip: Run "build.bat onefile" if you specifically want a single-file .exe.
endlocal
