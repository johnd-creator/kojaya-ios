#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/sync_branded_assets.sh
device=$(xcrun simctl list devices available -j | python3 -c '
import json,sys
phones = [d for runtime, devices in json.load(sys.stdin)["devices"].items()
          if "iOS-" in runtime for d in devices if d["name"].startswith("iPhone")]
print(next((d for d in phones if d["name"] in ("iPhone 16","iPhone 15")), phones[-1])["udid"])
')
mkdir -p build
work=$(mktemp -d "$PWD/build/journey.XXXXXXXX")
status=0
xcodebuild test -project Kojaya.xcodeproj -scheme Kojaya -destination "id=$device" \
  -parallel-testing-enabled NO -resultBundlePath "$work/demo.xcresult" || status=$?
xcrun xcresulttool export attachments --path "$work/demo.xcresult" --output-path "$work/attachments"
python3 - "$work/attachments" <<'PY'
from pathlib import Path
import json,sys,shutil
root = Path(sys.argv[1])
out = Path("build/screenshots")
out.mkdir(exist_ok=True)
names = ("01-login", "02-beranda", "03-simpanan", "04-transaksi", "05-validasi")
found = set()
for test in json.loads((root/"manifest.json").read_text()):
    for item in test["attachments"]:
        for name in names:
            if name in item["suggestedHumanReadableName"]:
                shutil.copyfile(root/item["exportedFileName"], out/(name+".png"))
                found.add(name)
assert found == set(names), (found, names)
PY
exit "$status"
