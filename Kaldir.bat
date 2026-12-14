@echo off
net session >nul 2>&1
if errorlevel 1 (
  echo.
  echo  Bu dosyaya SAG TIKLAYIP "Yonetici olarak calistir" secin.
  echo.
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0kaldir.ps1"
echo.
pause
