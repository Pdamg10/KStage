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
  --add-data "pets_catalog.json;." ^
  --collect-all winrt ^
  main.py

echo.
echo [OK] Build complete: windows\dist\KStage-Windows.exe
endlocal
