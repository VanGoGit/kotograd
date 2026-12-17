@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist "build\3d\index.html" (
  echo Export the Web preset to build/3d/index.html first.
  pause
  exit /b 1
)
cd build\3d
python -c "import http.server as http, webbrowser; server = http.ThreadingHTTPServer(('127.0.0.1',0),http.SimpleHTTPRequestHandler); url = f'http://127.0.0.1:{server.server_port}/'; print(url, ' - Ctrl+C to stop'); webbrowser.open(url); server.serve_forever()"
if errorlevel 1 pause
popd
