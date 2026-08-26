"""NextToppers QR Print V2.2 runtime loader.

The connected GitHub transport has per-write size limits, so the tested V2.2
application core and stylesheet are stored as compressed Base64 text parts under
app/runtime_v22/.  This loader verifies SHA-256, materializes app.css, and executes
the exact tested application source.  The downloadable ZIP contains normal readable
source files and does not need this transport loader.
"""
from __future__ import annotations

import base64
import gzip
import hashlib
from pathlib import Path

APP_DIR = Path(__file__).resolve().parent
RUNTIME = APP_DIR / "runtime_v22"
STATIC = APP_DIR / "static"
STATIC.mkdir(parents=True, exist_ok=True)


def _read_parts(prefix: str, expected_sha256: str) -> bytes:
    parts = sorted(RUNTIME.glob(prefix + ".*"))
    if not parts:
        raise RuntimeError(f"Missing V2.2 runtime parts: {prefix}")
    encoded = "".join(p.read_text(encoding="ascii").strip() for p in parts)
    raw = gzip.decompress(base64.b64decode(encoded))
    actual = hashlib.sha256(raw).hexdigest()
    if actual != expected_sha256:
        raise RuntimeError(
            f"V2.2 runtime integrity check failed for {prefix}: {actual}"
        )
    return raw


css = _read_parts(
    "app.css.gz.b64",
    "624c47e1e3122f3873b33591992f21d768b30640801eb2a11148864437c7dec3",
)
(STATIC / "app.css").write_bytes(css)

source = _read_parts(
    "core.py.gz.b64",
    "2b723444ec1f94b5e740dfd331a0585ff9726b05c76f25b7018fe100b1816e18",
)
exec(
    compile(source.decode("utf-8"), str(RUNTIME / "main.py"), "exec"),
    globals(),
    globals(),
)
