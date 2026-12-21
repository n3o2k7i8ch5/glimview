#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT_DIR/glimview/config.env"

ICON_PNG="$ROOT_DIR/glimview/assets/icon-1024.png"
ICON_SVG="$ROOT_DIR/glimview/assets/icon.svg"

cp "$ICON_PNG" "$ROOT_DIR/LumaView/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
sips -z 512 512 "$ICON_PNG" --out "$ROOT_DIR/LumaView/Assets.xcassets/AppIcon.appiconset/AppIcon-512.png" >/dev/null
cp "$ICON_PNG" "$ROOT_DIR/LumaView/Assets.xcassets/LumaLogo.imageset/LumaLogo-RoundedFrame.png"
cp "$ICON_SVG" "$ROOT_DIR/Branding/LumaAppIcon-RoundedFrame.svg"
cp "$ICON_SVG" "$ROOT_DIR/Branding/LumaLogo-RoundedFrame.svg"

/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName $APP_NAME" "$ROOT_DIR/LumaView/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleName $APP_NAME" "$ROOT_DIR/LumaView/Info.plist"

python3 - "$ROOT_DIR" "$APP_NAME" "$BUNDLE_ID" "$GITHUB_OWNER" "$GITHUB_REPO" "$WEBSITE_URL" "$UPSTREAM_REPO" <<'PY'
import glob
import os
import re
import sys

root, app_name, bundle_id, gh_owner, gh_repo, website_url, upstream_repo = sys.argv[1:]

def replace_file(rel_path, transform):
    path = os.path.join(root, rel_path)
    with open(path, "r", encoding="utf-8") as f:
        original = f.read()
    updated = transform(original)
    if updated != original:
        with open(path, "w", encoding="utf-8") as f:
            f.write(updated)

replace_file("LumaView.xcodeproj/project.pbxproj", lambda s: (
    s.replace("com.lumaview.browser.uitests", f"{bundle_id}.uitests")
     .replace("com.lumaview.browser.tests", f"{bundle_id}.tests")
     .replace("com.lumaview.browser", bundle_id)
))

def patch_update_checker(s):
    s = re.sub(
        r'static let developer = URL\(string: "https://github\.com/[^"]+"\)!',
        f'static let developer = URL(string: "https://github.com/{gh_owner}")!',
        s,
    )
    s = re.sub(
        r'static let repositorySlug = "[^"]+"',
        f'static let repositorySlug = "{gh_repo}"',
        s,
    )
    s = re.sub(
        r'let root = "https://[^"]+"',
        f'let root = "{website_url}"',
        s,
    )
    s = s.replace('"LumaView update checker"', f'"{app_name} update checker"')
    return s

replace_file("LumaView/UpdateChecker.swift", patch_update_checker)

replace_file("LumaView/LumaAboutWindow.swift", lambda s: (
    s.replace('number.map { "LumaView \\($0)"', f'number.map {{ "{app_name} \\($0)"')
     .replace('Text("LumaView")', f'Text("{app_name}")')
))

def patch_app_swift(s):
    for old in (
        "About LumaView", "关于 LumaView", "LumaViewについて",
        "Hide LumaView", "隐藏 LumaView", "LumaViewを隠す",
        "Quit LumaView", "退出 LumaView", "LumaViewを終了",
        "LumaView Help", "LumaView 帮助", "LumaViewヘルプ",
    ):
        s = s.replace(f'"{old}"', f'"{old.replace("LumaView", app_name)}"')
    s = s.replace('NSTextField(labelWithString: "LumaView")', f'NSTextField(labelWithString: "{app_name}")')
    s = s.replace('setAccessibilityLabel("LumaView")', f'setAccessibilityLabel("{app_name}")')
    return s

replace_file("LumaView/LumaViewApp.swift", patch_app_swift)

replace_file("LumaView/ContentView.swift", lambda s: (
    s.replace('Text("LumaView")', f'Text("{app_name}")')
     .replace('.accessibilityLabel("LumaView")', f'.accessibilityLabel("{app_name}")')
))

replace_file("LumaView/ImageCanvasView.swift", lambda s: (
    s.replace('Text("LumaView")', f'Text("{app_name}")')
     .replace('?? "LumaView"', f'?? "{app_name}"')
))

replace_file("LumaView/ImageBrowserStore.swift", lambda s: (
    s.replace('?? "LumaView"', f'?? "{app_name}"')
     .replace('? "LumaView" :', f'? "{app_name}" :')
))

replace_file("LumaView/LumaSettingsView.swift", lambda s: (
    s.replace('?? "LumaView"', f'?? "{app_name}"')
))

for path in glob.glob(os.path.join(root, "LumaView/Resources/*.lproj/Localizable.strings")):
    with open(path, "r", encoding="utf-8") as f:
        content = f.read()
    updated = content.replace("LumaView", app_name)
    if updated != content:
        with open(path, "w", encoding="utf-8") as f:
            f.write(updated)

def patch_readme(s):
    header = (
        f"# {app_name}\n\n"
        f"**A lightweight native image viewer for macOS.**\n\n"
        f"> Based on [LumaView](https://github.com/{upstream_repo}) "
        f"(MIT License, Copyright © 2026 LumaView contributors). See [LICENSE](LICENSE) for details.\n"
    )
    if s.startswith(f"# {app_name}\n"):
        return s
    return re.sub(
        r'^# LumaView\n+\*\*A lightweight native image viewer for macOS\.\*\*\n+',
        header + "\n",
        s,
        count=1,
    )

replace_file("README.md", patch_readme)
PY

echo "Rebrand applied: $APP_NAME ($BUNDLE_ID) -> https://github.com/$GITHUB_REPO"
