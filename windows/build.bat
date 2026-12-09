@echo off
setlocal
cd /d "%~dp0"

echo ==> Installing KStage Windows dependencies...
python -m pip install --upgrade pip
python -m pip install -r requirements.txt pyinstaller

echo ==> Building KStage-Windows.exe...
pyinstaller ^
  --noconfirm ^
  --clean ^
  --onefile ^
  --windowed ^
  --name KStage-Windows ^
  --add-data "..\contents\ui\stages\pixelPets.js;." ^
  --hidden-import winrt.windows.media.control ^
  --hidden-import winrt.windows.storage.streams ^
  main.py

echo.
echo [OK] Build complete: windows\dist\KStage-Windows.exe
endlocal
