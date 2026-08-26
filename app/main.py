"""GitHub readable multipart loader for the tested NextToppers V2.2 release.

The application core and CSS are split into small readable text parts only because
the connected repository transport has per-write size limits. At runtime this loader
reconstructs app.css and executes the exact concatenated application source.
"""
from pathlib import Path

APP_DIR = Path(__file__).resolve().parent
PARTS = APP_DIR / "source_parts"
STATIC = APP_DIR / "static"
STATIC.mkdir(parents=True, exist_ok=True)

css = "".join(p.read_text(encoding="utf-8") for p in sorted(PARTS.glob("app.css.part*")))
if not css:
    raise RuntimeError("Missing V2.2 CSS source parts")
(STATIC / "app.css").write_text(css, encoding="utf-8")
source = "".join(p.read_text(encoding="utf-8") for p in sorted(PARTS.glob("main.py.part*")))
if not source:
    raise RuntimeError("Missing V2.2 application source parts")
exec(compile(source, str(PARTS / "main.py.concatenated"), "exec"), globals(), globals())
