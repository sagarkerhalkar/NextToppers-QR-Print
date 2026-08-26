# GitHub source layout

The tested V2.2 application core is stored in readable multipart files under `app/source_parts/` because the connected repository transport has per-write size limits. `app/main.py` concatenates those readable parts at startup, reconstructs `app/static/app.css`, then executes the exact tested application source. This is only a repository transport layout; the downloadable ZIP contains the normal single-file `app/main.py` and normal `app/static/app.css`.
