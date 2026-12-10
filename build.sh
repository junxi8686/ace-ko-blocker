#!/bin/sh
set -e
cd "$(dirname "$0")"
python3 - <<'PY'
import zipfile, os
out = "../ace-ko-blocker-v1.0.zip"
keep = ["module.prop", "customize.sh", "post-fs-data.sh", "service.sh", "guard.sh",
        "modules.list", "force", "dryrun", "uninstall.sh",
        "META-INF/com/google/android/update-binary", "META-INF/com/google/android/updater-script"]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in keep:
        if os.path.exists(f):
            z.write(f)
print("built", out)
PY
