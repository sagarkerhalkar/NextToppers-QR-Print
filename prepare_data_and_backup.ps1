param(
  [string]$AppRoot = (Split-Path -Parent $MyInvocation.MyCommand.Path),
  [string]$Version = '2.2.0'
)
$ErrorActionPreference = 'Stop'

function Add-Candidate([System.Collections.Generic.List[string]]$list, [string]$path) {
  if ([string]::IsNullOrWhiteSpace($path)) { return }
  try { $full = [IO.Path]::GetFullPath($path) } catch { return }
  if (-not $list.Contains($full)) { $list.Add($full) }
}

function Read-Marker([string]$path) {
  try { if (Test-Path $path) { return (Get-Content $path -Raw).Trim() } } catch {}
  return ''
}

$root = [IO.Path]::GetFullPath($AppRoot)
$candidates = New-Object 'System.Collections.Generic.List[string]'
Add-Candidate $candidates (Read-Marker (Join-Path $root 'data_dir.txt'))
$installedRoots = @((Join-Path $env:ProgramFiles 'NextToppers QR Print'),(Join-Path ${env:ProgramFiles(x86)} 'NextToppers QR Print')) | Where-Object { $_ }
foreach($ir in $installedRoots) { Add-Candidate $candidates (Read-Marker (Join-Path $ir 'data_dir.txt')) }
if (Test-Path 'D:\') { Add-Candidate $candidates 'D:\NextToppersQRPrintData' }
if ($env:ProgramData) { Add-Candidate $candidates (Join-Path $env:ProgramData 'NextToppersQRPrint\data') }
Add-Candidate $candidates (Join-Path $root 'data')
try {
  $parent = Split-Path -Parent $root
  Get-ChildItem $parent -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -ne $root -and $_.Name -like 'NextToppers_QR_Print*' } |
    ForEach-Object { Add-Candidate $candidates (Join-Path $_.FullName 'data') }
} catch {}

$source = ''
foreach($c in $candidates) { if (Test-Path (Join-Path $c 'printer.db')) { $source = $c; break } }
$stable = ''
foreach($c in $candidates) {
  $lower = $c.ToLowerInvariant()
  if ($lower -like '*nexttoppersqrprintdata*' -or $lower -like '*programdata*nexttoppersqrprint*') { $stable = $c; break }
}
if (-not $stable) {
  if (Test-Path 'D:\') { $stable = 'D:\NextToppersQRPrintData' }
  elseif ($env:ProgramData) { $stable = Join-Path $env:ProgramData 'NextToppersQRPrint\data' }
  else { $stable = Join-Path $root 'data' }
}
$target = if ($source) {
  $sourceLower = $source.ToLowerInvariant()
  if ($sourceLower -like '*nexttoppers_qr_print*\data') { $stable } else { $source }
} else { $stable }

New-Item -ItemType Directory -Force $target | Out-Null
$backupRoot = Join-Path $target 'backups'
New-Item -ItemType Directory -Force $backupRoot | Out-Null
$versionMarker = Join-Path $backupRoot ('.backup-v' + $Version + '.done')
if ($source -and (Test-Path (Join-Path $source 'printer.db')) -and -not (Test-Path $versionMarker)) {
  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
  $backupDir = Join-Path $backupRoot ('pre-v' + $Version + '-' + $stamp)
  New-Item -ItemType Directory -Force $backupDir | Out-Null
  Copy-Item (Join-Path $source 'printer.db') (Join-Path $backupDir 'printer.db') -Force
  if (Test-Path (Join-Path $source 'app_secret.key')) { Copy-Item (Join-Path $source 'app_secret.key') (Join-Path $backupDir 'app_secret.key') -Force }
  @('NextToppers QR Print automatic pre-upgrade backup',('Version: ' + $Version),('Created: ' + (Get-Date).ToString('s')),('Source data: ' + $source),('Target data: ' + $target),'printer.db contains users/password hashes, jobs and settings.','app_secret.key protects encrypted OAuth/payment secrets.') | Set-Content (Join-Path $backupDir 'BACKUP_INFO.txt') -Encoding UTF8
  Set-Content $versionMarker $backupDir -Encoding UTF8
}
if ($source -and $source -ne $target) {
  Copy-Item (Join-Path $source 'printer.db') (Join-Path $target 'printer.db') -Force
  if (Test-Path (Join-Path $source 'app_secret.key')) { Copy-Item (Join-Path $source 'app_secret.key') (Join-Path $target 'app_secret.key') -Force }
}
Set-Content (Join-Path $root 'data_dir.txt') $target -Encoding ASCII
Write-Output $target
