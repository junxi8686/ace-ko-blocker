#!/bin/sh
set -e
cd "$(dirname "$0")"
python3 - <<'PY'
import zipfile, os, stat
out = "../ace-ko-blocker-v1.0.zip"
keep = ["module.prop", "customize.sh", "post-fs-data.sh", "service.sh", "do_once.sh",
        "apply_now.sh", "modules.list", "force", "dryrun", "uninstall.sh", "README.md"]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in keep:
        if not os.path.exists(f):
            raise SystemExit("missing: " + f)
        st = os.stat(f)
        zi = zipfile.ZipInfo(f, date_time=(2026, 12, 10, 20, 0, 0))
        zi.external_attr = (st.st_mode & 0xFFFF) << 16
        zi.compress_type = zipfile.ZIP_DEFLATED
        with open(f, "rb") as fh:
            z.writestr(zi, fh.read())
print("built", out)
PY
