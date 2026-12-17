@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist "build\3d\index.html" (
  echo Export the Web preset to build/3d/index.html first.
  pause
  exit /b 1
)
python play_3d.py
if errorlevel 1 pause
popd
