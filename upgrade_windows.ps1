param(
  [string]$OldDataDir = '',
  [string]$NewDataDir = '',
  [switch]$NoStart
)
$ErrorActionPreference = 'Stop'
$AppRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$backupRoot = Join-Path $AppRoot "backups\$stamp"
New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null

function Resolve-OldDataDir {
  param([string]$Explicit)
  if ($Explicit -and (Test-Path (Join-Path $Explicit 'printer.db'))) { return (Resolve-Path $Explicit).Path }

  $candidates = New-Object System.Collections.Generic.List[string]
  if ($env:NEXTTOPPERS_DATA_DIR) { $candidates.Add($env:NEXTTOPPERS_DATA_DIR) }

  $installedMarker = Join-Path ${env:ProgramFiles} 'NextToppers QR Print\data_dir.txt'
  if (Test-Path $installedMarker) {
    $marked = (Get-Content $installedMarker -Raw).Trim()
    if ($marked) { $candidates.Add($marked) }
  }

  $candidates.Add('D:\NextToppersQRPrintData')
  $candidates.Add((Join-Path $env:ProgramData 'NextToppersQRPrint\data'))
  $candidates.Add((Join-Path $AppRoot 'data'))

  $parent = Split-Path $AppRoot -Parent
  Get-ChildItem $parent -Directory -Filter 'NextToppers_QR_Print*' -ErrorAction SilentlyContinue | ForEach-Object {
    $candidates.Add((Join-Path $_.FullName 'data'))
  }

  $found = @()
  foreach ($dir in ($candidates | Select-Object -Unique)) {
    if ($dir -and (Test-Path (Join-Path $dir 'printer.db'))) {
      $db = Get-Item (Join-Path $dir 'printer.db')
      $found += [pscustomobject]@{ Path=$dir; Modified=$db.LastWriteTimeUtc }
    }
  }
  if (-not $found) { return $null }
  return ($found | Sort-Object Modified -Descending | Select-Object -First 1).Path
}

$old = Resolve-OldDataDir $OldDataDir
if (-not $old) {
  Write-Host ''
  Write-Host 'NO EXISTING NEXTTOPPERS DATABASE FOUND.' -ForegroundColor Yellow
  Write-Host 'Your current admin password cannot be preserved unless the old printer.db is available.' -ForegroundColor Yellow
  Write-Host 'Re-run with: powershell -File .\upgrade_windows.ps1 -OldDataDir "D:\your-old-data-folder"' -ForegroundColor Yellow
  exit 3
}

if (-not $NewDataDir) { $NewDataDir = $old }
New-Item -ItemType Directory -Path $NewDataDir -Force | Out-Null

Write-Host "Existing data found: $old" -ForegroundColor Cyan
Write-Host "Backup folder       : $backupRoot" -ForegroundColor Cyan
Write-Host "New data folder     : $NewDataDir" -ForegroundColor Cyan

Get-ChildItem $old -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'cache' } | ForEach-Object {
  if ($_.PSIsContainer) {
    Copy-Item $_.FullName (Join-Path $backupRoot $_.Name) -Recurse -Force
  } else {
    Copy-Item $_.FullName (Join-Path $backupRoot $_.Name) -Force
  }
}

if ((Resolve-Path $old).Path -ne (Resolve-Path $NewDataDir).Path) {
  foreach ($name in @('printer.db','app_secret.key')) {
    $src = Join-Path $old $name
    if (Test-Path $src) { Copy-Item $src (Join-Path $NewDataDir $name) -Force }
  }
}

Set-Content -Path (Join-Path $AppRoot 'data_dir.txt') -Value $NewDataDir -Encoding UTF8

Write-Host ''
Write-Host 'BACKUP COMPLETE.' -ForegroundColor Green
Write-Host 'Your existing admin users/password hashes and app settings are preserved in printer.db.' -ForegroundColor Green
Write-Host 'Do NOT delete app_secret.key; it is required to decrypt saved Google Drive/payment secrets.' -ForegroundColor Green

if (-not $NoStart) {
  Write-Host 'Starting upgraded app...'
  Start-Process -FilePath (Join-Path $AppRoot 'start_windows.bat') -WorkingDirectory $AppRoot
}
