"""Make the iPhone/iPad app's web content: the shared UI plus the browser engine, fully offline.

The iOS app (ios/PresetPickerIOS.xcodeproj) is a small SwiftUI wrapper around the web version:
presetpicker/ui/ (index.html, app.css, app.js, fonts) + site/app/engine.js + site/app/webapi.js,
with exifr bundled from ios/vendor instead of loaded from a CDN. Xcode runs this before every
build (Run Script phase); the output folder ios/PresetPicker/Web is not checked in.
"""
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from presetpicker import __version__  # noqa: E402

UI, WEB, VENDOR = ROOT / "presetpicker" / "ui", ROOT / "site" / "app", ROOT / "ios" / "vendor"
OUT = ROOT / "ios" / "PresetPicker" / "Web"

OUT.mkdir(parents=True, exist_ok=True)
for name in ("app.css", "app.js"):
    shutil.copy2(UI / name, OUT / name)
for name in ("engine.js", "webapi.js"):
    shutil.copy2(WEB / name, OUT / name)
shutil.copy2(VENDOR / "exifr-7.1.3.umd.js", OUT / "exifr.js")
shutil.copytree(UI / "fonts", OUT / "fonts", dirs_exist_ok=True)

html = (UI / "index.html").read_text()
html = html.replace('<html lang="en">', f'<html lang="en" data-version="{__version__} (iOS)" class="ios">', 1)
# Let the page draw under the status bar and home bar (app.css adds the safe-area padding).
html = html.replace('content="width=device-width,initial-scale=1"',
                    'content="width=device-width,initial-scale=1,viewport-fit=cover"', 1)
scripts = ('<script src="exifr.js"></script>\n'
           '<script src="engine.js"></script>\n<script src="webapi.js"></script>\n')
html, n = re.subn(r'<script src="app.js"></script>', scripts + '<script src="app.js"></script>', html)
assert n == 1, "app.js script tag not found"
(OUT / "index.html").write_text(html)
print("iOS web content written to", OUT)
