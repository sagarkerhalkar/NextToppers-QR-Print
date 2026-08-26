# NextToppers QR Print V2.2.0

Commercial Windows LAN/Wi-Fi self-service printing with customer/staff printing, automatic pricing, host approval/payment, Google Drive archival, universal document conversion, reports, Windows service autostart, fast local print cache, and backup-safe upgrades.

## Fast LAN/Wi-Fi print architecture

Google Drive is no longer in the critical print path.

```text
Customer / Staff browser
        |
        | LAN / Wi-Fi upload
        v
Local SSD/NVMe cache ----------------------> Local print worker
        |                                         |
        | background                              v
        +-----------------------------> Windows spooler / printer
        |
        +----> Background Drive worker ----> Google Drive
                       |
                       v
                 upload confirmed
                       |
                       +--> cache deleted when print/approval no longer needs it
```

The browser sends the file once to the Windows print server. The server stores a short-lived print-ready copy in the selected local cache and can print from it immediately. Google Drive upload runs independently in the backend, so slow internet/Drive response does not delay normal LAN printing.

For customer jobs waiting for host approval, the local file intentionally remains cached even if Drive upload finishes first. This makes the later **Approve & Print** action fast. After printing/rejection is finished and Drive has a safe copy, the cache file is removed automatically.

Default tuning:

- `PRINT_CACHE_TTL_MINUTES=360`
- `PRINT_CACHE_MAX_GB=5`
- `DRIVE_UPLOAD_WORKERS=3`
- `PRINT_WORKERS=2`
- `NEXTTOPPERS_CACHE_DIR` can override the cache location.

Use a local SSD/NVMe data/cache folder. Do not put the fast cache on a network share.

## V2.2 safe upgrade / backup

A new ZIP must not silently create a fresh database. V2.2 therefore preserves the existing durable data before the new version starts.

Recommended ZIP upgrade:

`upgrade_and_start.bat`

It runs `prepare_data_and_backup.ps1`, stops the installed service if present, finds the existing data folder and creates a timestamped backup before starting the new build.

The script searches:

1. `data_dir.txt` beside the new app.
2. The currently installed NextToppers QR Print data marker.
3. `D:\NextToppersQRPrintData`.
4. `C:\ProgramData\NextToppersQRPrint\data`.
5. `data` inside the current ZIP.
6. `data` inside older `NextToppers_QR_Print*` folders beside the new ZIP.

Backup location:

`<DATA_DIR>\backups\pre-v2.2.0-YYYYMMDD-HHMMSS\`

Backup contents:

- `printer.db` — Admin/operator/staff users, password hashes, jobs, reports and settings.
- `app_secret.key` — encryption material for stored OAuth/payment secrets.
- `BACKUP_INFO.txt` — backup source, target, version and time.

The cache is deliberately not copied into backups, so old temporary print files cannot fill the drive.

### Admin password preservation

The Admin password is not stored in plaintext. Its secure password hash is inside `printer.db`. Because V2.2 backs up and reuses/migrates the existing `printer.db`, your current Admin password stays exactly the same after upgrade. V2.2 does not reset an existing database to `ChangeMe123!`.

The app cannot display/recover the old plaintext password from the hash. If you want to change it, use **My Password** or Admin user reset.

## Fixed URLs

- Customer: `http://SERVER-IP:8765/`
- Staff: `http://SERVER-IP:8765/staff`
- Admin: `http://SERVER-IP:8765/admin`

The Staff URL/QR stays fixed. Admin Enable/Disable controls Staff Printing; the Staff URL does not rotate.

## Customer / Staff behavior

- Admin can enable/disable **Customer Name Required**.
- When enabled, customer name is recorded with queue, approvals and reports.
- Staff must enter their name before printing.
- Staff sees no amount/payment and can auto-print when Staff Printing is enabled.
- Customer amount is calculated automatically from pages, copies, B/W/Colour and paper size.
- Customer cannot choose the physical Windows printer; only Admin chooses it.

## Supported files

- PDF: `.pdf`
- Word: `.doc`, `.docx`, `.rtf`, `.odt`
- Excel: `.xls`, `.xlsx`, `.xlsm`, `.ods`, `.csv`
- PowerPoint: `.ppt`, `.pptx`, `.odp`
- Text: `.txt`
- Images: JPG/JPEG/JFIF, PNG, BMP, TIFF, GIF, WebP, HEIC/HEIF, AVIF, ICO
- Vector: SVG, EMF, WMF

Office/OpenDocument files are converted to temporary PDF before page counting/printing. Temporary conversion files are removed automatically.

## Local storage

Permanent customer/staff documents: **Google Drive**.

The selected local data folder contains:

- `printer.db` — durable job/user/settings metadata.
- `app_secret.key` — local encryption/session key.
- `cache\` — bounded short-lived fast print cache.
- `backups\` — small pre-upgrade DB/key backups.

If `D:` exists, the installer prefers `D:\NextToppersQRPrintData`; otherwise it falls back to `C:\ProgramData\NextToppersQRPrint\data`. Another local SSD can be selected during installation.

## Google Drive

Use a Google Desktop OAuth client. Google Drive API must be enabled in the same Google Cloud project as the OAuth client. Saved OAuth/payment secrets are encrypted locally.

Default configured Drive folder ID:

`1UyFQCt6gBZ9wkeNWPGWmkL4jJj0Kugdu`

## Payment modes

- Approval only.
- Payment or approval.
- Razorpay with server-side verification and automatic printing after captured payment.
- Manual UPI QR with host verification.

## Reports

Admin can filter jobs by date/type/status and download CSV/PDF reports. Customer names (when enabled) and Staff names are included.

## Code map — how the project works

- `app/main.py` — FastAPI server; SQLite DB; authentication; customer/staff submission; pricing; approvals/payments; Google Drive integration; background Drive uploader; local cache lifecycle; print worker; Windows/Sumatra printing; reports; Admin routes.
- `app/launcher.py` — standalone/installed startup environment, LAN address detection, stable data-folder selection and stale-temp cleanup.
- `app/windows_service.py` — Windows Service entry point used for automatic startup after PC reboot and service recovery.
- `app/templates/` — customer, staff and Admin HTML pages.
- `app/static/app.css` — responsive UI for mobile, tablet, laptop and desktop browsers.
- `prepare_data_and_backup.ps1` — detects old data, creates the pre-upgrade backup, migrates `printer.db`/`app_secret.key` when required, writes `data_dir.txt`.
- `upgrade_and_start.bat` — safest ZIP upgrade/start entry point.
- `start_windows.bat` — source-mode Windows launcher; also runs data/backup detection if started directly.
- `ensure_lan_firewall.ps1` — creates/checks the Windows LocalSubnet firewall rule for TCP 8765.
- `ensure_print_engine.ps1` — finds/prepares SumatraPDF for unattended PDF printing.
- `ensure_document_engine.ps1` — finds/prepares LibreOffice for Word/Excel/PowerPoint conversion.
- `installer/NextToppersQRPrint.iss` — Inno Setup installer, data-drive selection and Windows Service installation/recovery.
- `tests/test_smoke.py` — workflow, security, customer/staff and fast-cache regression tests.

## Windows autostart

The packaged installer registers `NextToppersQRPrint` as an **Automatic Windows Service**. Windows starts it at boot and service recovery is configured to restart it after failures.

## Security

- Admin passwords are hashed; plaintext passwords are not stored.
- OAuth/payment secrets are encrypted using the matching `app_secret.key`.
- Public Swagger/ReDoc are disabled.
- Admin writes are protected against cross-site requests and login throttling is enabled.
- Customer cannot select the Windows printer.
- Runtime DBs, OAuth JSON, refresh tokens, payment secrets, `.env` and private keys must not be committed.
- Cache files are lifecycle-managed temporary data, not permanent local document storage.

## Testing

V2.2 local regression result: **19/19 automated tests passed**. Python compilation also passed before packaging.

## Branch policy

Only two branches are supported for releases:

- `main` — current V2.2 Fast Cache + Safe Upgrade.
- `last-working` — previous stable V2.1 Fast LAN Cache rollback reference.

Older experimental/archive branches are legacy only and are not part of the supported release process.

## Upgrade rule

For a ZIP upgrade, run **`upgrade_and_start.bat`**. Do not manually overwrite/delete the old data folder.
