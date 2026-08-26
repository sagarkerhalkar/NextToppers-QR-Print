@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title NextToppers QR Print V2.2 - Safe Upgrade + Fast LAN Cache

echo ============================================================
echo NextToppers QR Print V2.2 SAFE UPGRADE
echo - Backs up existing DB + encryption key once
echo - Keeps current Admin password, users, jobs, Drive and settings
echo - Uses local fast cache for printing; Drive uploads in background
echo ============================================================
echo.

echo Stopping existing installed service if present...
sc query NextToppersQRPrint >nul 2>&1
if not errorlevel 1 (
  sc stop NextToppersQRPrint >nul 2>&1
  timeout /t 3 /nobreak >nul
)

for /f "usebackq delims=" %%D in (`powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0prepare_data_and_backup.ps1" -AppRoot "%~dp0" -Version "2.2.0"`) do set "NEXTTOPPERS_DATA_DIR=%%D"
if not defined NEXTTOPPERS_DATA_DIR (
  echo ERROR: Could not prepare/backup data folder.
  pause
  exit /b 10
)

echo Data folder : %NEXTTOPPERS_DATA_DIR%
echo Backup folder: %NEXTTOPPERS_DATA_DIR%\backups
echo.
call "%~dp0start_windows.bat"
exit /b %errorlevel%
