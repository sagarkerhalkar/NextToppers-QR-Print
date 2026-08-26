# NextToppers QR Print V2.2.0

Commercial LAN self-service printing for Windows with Google Drive document storage, customer/staff printing, host approval, optional Razorpay/manual payment, reports, universal file conversion, Windows service autostart, fast local print cache, and safe upgrade/backup support.

## V2.2 Fast LAN/Wi-Fi printing

Google Drive is removed from the critical print path. The browser uploads the document once to the Windows print server. The server writes a short-lived print-ready PDF into the selected local SSD cache. Printing and approval use that local cached PDF, while Google Drive upload runs in a background worker.

Fast print path:

`Browser -> LAN/Wi-Fi -> local cache -> Windows spooler -> printer`

Background archive path:

`local cache -> background Drive uploader -> Google Drive -> cache cleanup`

Staff auto-print can start from the local cache immediately while Drive is uploading. Customer approval/payment printing also uses the local cache, so approval does not trigger a Drive download. For full-document Auto-orientation printing, SumatraPDF can print directly from the cached PDF without creating another temporary PDF.

The cache is removed only after Drive has a safe copy and printing/rejection no longer needs the local file. A customer job waiting for approval stays cached intentionally; deleting it immediately after Drive upload would make approval slow again. Interrupted Drive uploads are retried/resumed after service restart.

Default cache controls:
- `PRINT_CACHE_TTL_MINUTES=360`
- `PRINT_CACHE_MAX_GB=5`
- `DRIVE_UPLOAD_WORKERS=3`
- `PRINT_WORKERS=2`

Use a local SSD/NVMe for the data/cache folder. Do not place the cache on a network share.

## V2.2 Safe upgrade and admin-password preservation

The Admin password is not stored in plain text. Its password hash and user record are inside `printer.db`. Google/payment secrets stored in the database are encrypted using `app_secret.key`.

**Do not upgrade by deleting or replacing these files.** V2.2 adds an upgrade helper:

1. Extract the new ZIP.
2. Run `UPGRADE_AND_START.bat` as Administrator.
3. It searches the installed data marker, `D:\NextToppersQRPrintData`, `C:\ProgramData\NextToppersQRPrint\data`, and nearby older release folders.
4. It creates a timestamped backup under `backups\YYYYMMDD_HHMMSS`.
5. It preserves `printer.db` and `app_secret.key`, so the current Admin password/users, history, printer/settings, Google Drive connection and encrypted payment settings remain usable.
6. It starts the upgraded application.

Use `BACKUP_ONLY.bat` when you only want the backup.

The Windows installer also detects the previous data location and defaults to it. Before an upgrade it backs up `printer.db` and `app_secret.key`; if a new data drive is selected, those identity/configuration files are copied to the new location.

## Fixed URLs

- Customer: `http://SERVER-IP:8765/`
- Staff: `http://SERVER-IP:8765/staff`
- Admin: `http://SERVER-IP:8765/admin`

The Staff URL/QR is fixed. Admin Enable/Disable controls Staff Printing; the URL does not rotate.

## Customer / Staff rules

- Admin can enable/disable Customer Name Required.
- When enabled, Customer Name is saved with queue, approval and reports.
- Staff enters name before printing.
- Staff sees no amount/payment and can auto-print when Staff Printing is enabled.
- Customer price is calculated from pages, copies, B/W/Colour and paper size.
- Customer cannot select the Windows printer; only Admin controls the printer.

## Supported files

- PDF: `.pdf`
- Word: `.doc`, `.docx`, `.rtf`, `.odt`
- Excel: `.xls`, `.xlsx`, `.xlsm`, `.ods`, `.csv`
- PowerPoint: `.ppt`, `.pptx`, `.odp`
- Text: `.txt`
- Images: JPG/JPEG/JFIF, PNG, BMP, TIFF, GIF, WebP, HEIC/HEIF, AVIF, ICO
- Vector: SVG, EMF, WMF

Office/OpenDocument files are converted to temporary PDF before page counting/printing. Temporary conversion files are deleted automatically.

## Storage design

Permanent customer/staff documents: **Google Drive**.

Local data folder contains:
- `printer.db` — jobs, users/password hashes, settings and audit/history metadata.
- `app_secret.key` — encryption key for stored secrets.
- `cache\` — temporary print-ready PDFs used for fast LAN/Wi-Fi printing.
- `backups\` — small timestamped configuration/database backups.

If D: exists, the installer prefers `D:\NextToppersQRPrintData`; otherwise it falls back to `C:\ProgramData\NextToppersQRPrint\data`. Admin can choose another local SSD/drive during installation.

## Google Drive

Use a Google Desktop OAuth client. The Google Drive API must be enabled in the same Google Cloud project as the OAuth client. Saved OAuth/payment secrets are encrypted locally.

Default Drive folder ID:

`1UyFQCt6gBZ9wkeNWPGWmkL4jJj0Kugdu`

## Payment modes

- Approval only
- Payment or approval
- Razorpay with server-side verification and automatic printing after captured payment
- Manual UPI QR with host verification

## Reports

Admin can filter jobs by date/type/status and download CSV/PDF reports. Customer names (when enabled) and Staff names are included.

## Major code map

- `app/main.py` — FastAPI routes, authentication, upload/quote, customer/staff flow, approval/payment, reports, Google Drive, local cache, background upload workers, print workers and Windows spool logic.
- `app/launcher.py` — LAN IPv4 detection, selected data-drive loading, startup environment and stale temporary cleanup.
- `app/windows_service.py` — Windows Service entry point used for automatic startup and recovery.
- `app/templates/` — customer, staff and admin HTML screens.
- `app/static/app.css` — responsive commercial UI for mobile/tablet/laptop/desktop.
- `installer/NextToppersQRPrint.iss` — EXE installer, data-drive selection, safe-upgrade backup, service installation, recovery and bootstrap tasks.
- `upgrade_windows.ps1` — ZIP-to-ZIP safe upgrade; discovers old data, creates backup and preserves the current password/settings.
- `UPGRADE_AND_START.bat` — one-click supported ZIP upgrade path.
- `BACKUP_ONLY.bat` — backup without starting the new version.
- `ensure_print_engine.ps1` — SumatraPDF unattended print-engine detection/bootstrap.
- `ensure_document_engine.ps1` — LibreOffice detection/bootstrap for Word/Excel/PowerPoint conversion.
- `ensure_lan_firewall.ps1` — Windows Firewall LocalSubnet rule for TCP 8765.
- `tests/test_smoke.py` — application, workflow/security and fast-cache regression tests.

## Windows service / autostart

Packaged installations register `NextToppersQRPrint` as a Windows Service with Automatic startup. Windows starts it after reboot, and service-recovery actions restart it after failures.

## Security model

- Admin passwords are hashed; no plain-text password is stored in the database.
- OAuth/payment secrets are encrypted at rest using `app_secret.key`.
- Public Swagger/ReDoc are disabled.
- Admin writes are protected against cross-site requests and login throttling is enabled.
- Customer cannot choose the physical Windows printer.
- Runtime databases, secrets, OAuth JSON and private keys must never be committed to GitHub.
- Temporary cached documents are lifecycle-managed and are not permanent local storage.

## CI / testing

V2.2 local regression result: **17/17 automated tests passed**.

CI should compile the Python source, validate dependencies and run the automated test suite on Windows and Ubuntu before release packaging.

## Branch policy

Only two branches are considered active:

- `main` — current new update (V2.2 Fast Cache + Safe Upgrade)
- `last-working-v2.1` — rollback/last-known-working reference

Old experimental/archive branches are not part of the supported release process.

## Upgrade rule

**For ZIP upgrades, run `UPGRADE_AND_START.bat`. Do not overwrite the old `data` folder manually.**
