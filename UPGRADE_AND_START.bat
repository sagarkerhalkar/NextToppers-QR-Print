@echo off
setlocal
cd /d "%~dp0"
title NextToppers QR Print V2.2 Safe Upgrade

echo ============================================================
echo NextToppers QR Print V2.2 - SAFE UPGRADE
echo ============================================================
echo This will:
echo  1. Find the previous printer.db automatically
echo  2. Back it up with app_secret.key and settings
echo  3. Keep your CURRENT admin password/users
echo  4. Start the V2.2 fast-cache app
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0upgrade_windows.ps1"
if errorlevel 1 (
  echo.
  echo UPGRADE DID NOT START. Read the message above.
  pause
  exit /b 1
)
exit /b 0
