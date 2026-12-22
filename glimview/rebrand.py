#!/usr/bin/env python3
"""Turns a clean copy of the LumaView source into GlimView.

Usage: rebrand.py <folder with the LumaView source>

Every difference between GlimView and LumaView is in this file or in the files
it copies from glimview/. A change that no longer fits the source stops the
script, so an update of LumaView can never silently drop one.
"""
import re
import shutil
import sys
from pathlib import Path

LAYER = Path(__file__).resolve().parent
ROOT = Path(sys.argv[1]).resolve()
CONFIG = dict(re.findall(r'^(\w+)="(.*)"$', (LAYER / "config.env").read_text(), re.M))
APP = CONFIG["APP_NAME"]
BUNDLE_ID = CONFIG["BUNDLE_ID"]
WEBSITE = CONFIG["WEBSITE_URL"]
DEVELOPER = CONFIG["DEVELOPER_URL"]
REPOSITORY = CONFIG["GITHUB_REPO"]
OWNER = REPOSITORY.split("/")[0]
UPSTREAM = CONFIG["UPSTREAM_REPO"]
UPSTREAM_OWNER = UPSTREAM.split("/")[0]


class Source:
    """One LumaView file. Leaving the `with` block saves it."""

    def __init__(self, path):
        self.path = ROOT / path
        self.name = path

    def __enter__(self):
        if not self.path.exists():
            self.fail("the file is gone")
        self.text = self.path.read_text(encoding="utf-8")
        return self

    def __exit__(self, error, *_):
        if error is None:
            self.path.write_text(self.text, encoding="utf-8")

    def fail(self, reason):
        sys.exit(f"rebrand.py: {self.name}: {reason}")

    def replace(self, old, new, count=1):
        """Replaces `old`. `count=None` accepts any number of places, but at least one."""
        found = self.text.count(old)
        if found == 0 or (count is not None and found != count):
            self.fail(f"expected {count or 'at least 1'}, found {found}:\n{old}")
        self.text = self.text.replace(old, new)

    def replace_pattern(self, pattern, new, count):
        self.text, found = re.subn(pattern, new, self.text)
        if found != count:
            self.fail(f"expected {count}, found {found}: {pattern}")

    def insert_before(self, anchor, new):
        self.replace(anchor, new + anchor)


def copy(source, target):
    (ROOT / target).parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(LAYER / source, ROOT / target)


def remove(path):
    if not (ROOT / path).exists():
        sys.exit(f"rebrand.py: {path}: the file is gone")
    (ROOT / path).unlink()


def own_files():
    copy("README.md", "README.md")
    copy("PRIVACY.md", "PRIVACY.md")
    copy("SECURITY.md", "SECURITY.md")
    copy("UpdateChecker.swift", "LumaView/UpdateChecker.swift")
    copy("UpdateCheckerTests.swift", "LumaViewTests/UpdateCheckerTests.swift")
    copy("Sparkle-LICENSE.txt", "LumaView/Resources/Sparkle-LICENSE.txt")
    copy("Package.resolved", "LumaView.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved")
    copy("assets/icon-1024.png", "LumaView/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png")
    copy("assets/icon-512.png", "LumaView/Assets.xcassets/AppIcon.appiconset/AppIcon-512.png")
    copy("assets/icon-1024.png", "LumaView/Assets.xcassets/LumaLogo.imageset/LumaLogo-RoundedFrame.png")
    copy("assets/icon.svg", "Branding/LumaAppIcon-RoundedFrame.svg")
    copy("assets/icon.svg", "Branding/LumaLogo-RoundedFrame.svg")
    remove("README.ja.md")
    remove("README.zh-CN.md")
    remove(".github/workflows/deploy-pages.yml")


def app_name():
    with Source("LumaView/ContentView.swift") as s:
        s.replace('Text("LumaView")', f'Text("{APP}")', None)
        s.replace('.accessibilityLabel("LumaView")', f'.accessibilityLabel("{APP}")', None)
    with Source("LumaView/ImageCanvasView.swift") as s:
        s.replace('Text("LumaView")', f'Text("{APP}")', None)
        s.replace('?? "LumaView"', f'?? "{APP}"', None)
    with Source("LumaView/ImageBrowserStore.swift") as s:
        s.replace('?? "LumaView"', f'?? "{APP}"', None)
        s.replace('? "LumaView" :', f'? "{APP}" :', None)
    with Source("LumaView/LumaSettingsView.swift") as s:
        s.replace('?? "LumaView"', f'?? "{APP}"', None)
    with Source("LumaView/LumaAboutWindow.swift") as s:
        s.replace('number.map { "LumaView \\($0)"', f'number.map {{ "{APP} \\($0)"')
        s.replace('Text("LumaView")', f'Text("{APP}")')
        s.replace(f'label: "{UPSTREAM_OWNER}"', f'label: "{CONFIG["DEVELOPER_NAME"]}"')
    with Source("LumaView/LumaViewApp.swift") as s:
        for title in (
            "About LumaView", "关于 LumaView", "LumaViewについて",
            "Hide LumaView", "隐藏 LumaView", "LumaViewを隠す",
            "Quit LumaView", "退出 LumaView", "LumaViewを終了",
            "LumaView Help", "LumaView 帮助", "LumaViewヘルプ",
        ):
            s.replace(f'"{title}"', f'"{title.replace("LumaView", APP)}"')
        s.replace('NSTextField(labelWithString: "LumaView")', f'NSTextField(labelWithString: "{APP}")')
        s.replace('setAccessibilityLabel("LumaView")', f'setAccessibilityLabel("{APP}")')
    for path in sorted((ROOT / "LumaView/Resources").glob("*.lproj/Localizable.strings")):
        with Source(path.relative_to(ROOT).as_posix()) as s:
            s.replace("LumaView", APP, None)


def updates():
    with Source("LumaView/LumaViewApp.swift") as s:
        s.replace("    private var updatePresenter: UpdateNoticePresenter?\n", "")
        s.replace("        updatePresenter = UpdateNoticePresenter(checker: updateChecker)\n", "")
        s.replace("""        // XCTest supplies this flag so UI coverage stays offline, deterministic and
        // independent of GitHub availability. Normal launches retain the update check.
        if ProcessInfo.processInfo.environment["LUMAVIEW_DISABLE_UPDATE_CHECK"] != "1" {
            Task { await updateChecker.checkForUpdate() }
        }
""", "")
        s.replace("""        startMonitoringMemoryPressure()
        // UI tests""", """        startMonitoringMemoryPressure()
        // Tests stay offline: XCTest sets the first variable, the UI tests set the second.
        let environment = ProcessInfo.processInfo.environment
        if environment["XCTestConfigurationFilePath"] == nil, environment["LUMAVIEW_DISABLE_UPDATE_CHECK"] != "1" {
            LumaViewWindowRegistry.shared.updateChecker.start()
        }
        // UI tests""")
        s.replace("""                Button(l.text("update.menu.check")) {
                    Task { await updateChecker.checkForUpdate(force: true, announceResult: true) }
                }
                .disabled(updateChecker.isChecking)
                if let update = updateChecker.availableUpdate {
                    Button(l.text("update.menu.available", update.version)) {
                        updateChecker.openDownloadPage()
                    }
                }
""", """                Button(l.text("update.menu.check")) {
                    updateChecker.checkForUpdates()
                }
                if let version = updateChecker.availableVersion {
                    Button(l.text("update.menu.available", version)) {
                        updateChecker.checkForUpdates()
                    }
                }
""")
    with Source("LumaView/LumaSettingsView.swift") as s:
        s.replace("""                    if updateChecker.isChecking { ProgressView().controlSize(.small) }
                    Button(l.text(updateChecker.isChecking ? "update.checking" : "update.menu.check")) {
                        Task { await updateChecker.checkForUpdate(force: true, announceResult: true) }
                    }
""", """                    Button(l.text("update.menu.check")) { updateChecker.checkForUpdates() }
""")
        s.replace("""                if let update = updateChecker.availableUpdate {
                    HStack {
                        Button(l.text("update.menu.available", update.version)) { updateChecker.openDownloadPage() }
                        Spacer(minLength: 12)
                        Button(l.text("button.downloadAndQuit")) { updateChecker.openDownloadAndQuit() }
                            .help(l.text("update.quitHint"))
                    }
                }
""", """                if let version = updateChecker.availableVersion {
                    Button(l.text("update.menu.available", version)) { updateChecker.checkForUpdates() }
                }
""")
    site = WEBSITE.removeprefix("https://").rstrip("/")
    for path in sorted((ROOT / "LumaView/Resources").glob("*.lproj/Localizable.strings")):
        with Source(path.relative_to(ROOT).as_posix()) as s:
            s.replace_pattern(r'("settings\.updatePrivacy" = ".*)GitHub', rf"\g<1>{site}", 1)
    with Source("LumaView/Info.plist") as s:
        s.replace("<string>LumaView</string>", f"<string>{APP}</string>")
        s.replace("<string>$(PRODUCT_NAME)</string>", f"<string>{APP}</string>")
        s.insert_before("    <key>NSPrincipalClass</key>", f"""    <key>SUFeedURL</key>
    <string>{WEBSITE}appcast.xml</string>
    <key>SUPublicEDKey</key>
    <string>{CONFIG["SPARKLE_PUBLIC_KEY"]}</string>
    <key>SUEnableAutomaticChecks</key>
    <true/>
    <key>SUVerifyUpdateBeforeExtraction</key>
    <true/>
    <key>SURequireSignedFeed</key>
    <true/>
    <key>SURequireFeedBundleIdentifier</key>
    <true/>
""")


def licenses():
    with Source("LumaView/LumaAboutWindow.swift") as s:
        s.replace('    case tablerIcons = "Tabler Icons"\n', '    case tablerIcons = "Tabler Icons"\n    case sparkle = "Sparkle"\n')
        s.replace("""        let name = self == .lumaView ? "LICENSE" : "Tabler-Icons-LICENSE"
        let fileExtension = self == .lumaView ? nil : "txt"
        guard let url = bundle.url(forResource: name, withExtension: fileExtension) else { return nil }
""", """        let name = switch self {
        case .lumaView: "LICENSE"
        case .tablerIcons: "Tabler-Icons-LICENSE.txt"
        case .sparkle: "Sparkle-LICENSE.txt"
        }
        guard let url = bundle.url(forResource: name, withExtension: nil) else { return nil }
""")
    with Source("THIRD-PARTY-NOTICES.md") as s:
        s.insert_before("## LumaView brand assets", """## Sparkle

The macOS app installs its updates with [Sparkle](https://sparkle-project.org) under the MIT License. The license is in `LumaView/Resources/Sparkle-LICENSE.txt` and in the app bundle.

""")


def project():
    test, test_build = "610000000000000000000001", "610000000000000000000002"
    notice, notice_build = "610000000000000000000003", "610000000000000000000004"
    package, product, product_build = "610000000000000000000005", "610000000000000000000006", "610000000000000000000007"
    sparkle = CONFIG["SPARKLE_VERSION"]
    with Source("LumaView.xcodeproj/project.pbxproj") as s:
        s.replace("com.lumaview.browser", BUNDLE_ID, 6)
        s.replace_pattern(r"MARKETING_VERSION = [^;]+;", f"MARKETING_VERSION = {CONFIG['VERSION']};", 2)
        s.replace_pattern(r"CURRENT_PROJECT_VERSION = [^;]+;", f"CURRENT_PROJECT_VERSION = {CONFIG['BUILD_NUMBER']};", 2)
        s.insert_before("/* End PBXBuildFile section */", f"""\t\t{test_build} /* UpdateCheckerTests.swift in Sources */ = {{isa = PBXBuildFile; fileRef = {test} /* UpdateCheckerTests.swift */; }};
\t\t{notice_build} /* Sparkle-LICENSE.txt in Resources */ = {{isa = PBXBuildFile; fileRef = {notice} /* Sparkle-LICENSE.txt */; }};
\t\t{product_build} /* Sparkle in Frameworks */ = {{isa = PBXBuildFile; productRef = {product} /* Sparkle */; }};
""")
        s.insert_before("/* End PBXFileReference section */", f"""\t\t{test} /* UpdateCheckerTests.swift */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = UpdateCheckerTests.swift; sourceTree = "<group>"; }};
\t\t{notice} /* Sparkle-LICENSE.txt */ = {{isa = PBXFileReference; lastKnownFileType = text; name = Sparkle-LICENSE.txt; path = Resources/Sparkle-LICENSE.txt; sourceTree = "<group>"; }};
""")
        s.replace("A2000000000000000000002A /* Tabler-Icons-LICENSE.txt */, ",
                  f"A2000000000000000000002A /* Tabler-Icons-LICENSE.txt */, {notice} /* Sparkle-LICENSE.txt */, ")
        s.replace("A1000000000000000000002A /* Tabler-Icons-LICENSE.txt in Resources */, ",
                  f"A1000000000000000000002A /* Tabler-Icons-LICENSE.txt in Resources */, {notice_build} /* Sparkle-LICENSE.txt in Resources */, ")
        s.replace("children = (A2000000000000000000000D /* LumaViewCoreTests.swift */)",
                  f"children = (A2000000000000000000000D /* LumaViewCoreTests.swift */, {test} /* UpdateCheckerTests.swift */)")
        s.replace("files = (A1000000000000000000000B /* LumaViewCoreTests.swift in Sources */)",
                  f"files = (A1000000000000000000000B /* LumaViewCoreTests.swift in Sources */, {test_build} /* UpdateCheckerTests.swift in Sources */)")
        s.replace("A30000000000000000000001 /* Frameworks */ = { isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ();",
                  f"A30000000000000000000001 /* Frameworks */ = {{ isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ({product_build} /* Sparkle in Frameworks */);")
        s.replace("dependencies = (); name = LumaView;",
                  f"dependencies = (); name = LumaView; packageProductDependencies = ({product} /* Sparkle */);")
        s.replace("mainGroup = A40000000000000000000001;",
                  f'mainGroup = A40000000000000000000001; packageReferences = ({package} /* XCRemoteSwiftPackageReference "Sparkle" */);')
        s.insert_before("\t};\n\trootObject = ", f"""
/* Begin XCRemoteSwiftPackageReference section */
\t\t{package} /* XCRemoteSwiftPackageReference "Sparkle" */ = {{ isa = XCRemoteSwiftPackageReference; repositoryURL = "https://github.com/sparkle-project/Sparkle"; requirement = {{ kind = exactVersion; version = {sparkle}; }}; }};
/* End XCRemoteSwiftPackageReference section */

/* Begin XCSwiftPackageProductDependency section */
\t\t{product} /* Sparkle */ = {{ isa = XCSwiftPackageProductDependency; package = {package} /* XCRemoteSwiftPackageReference "Sparkle" */; productName = Sparkle; }};
/* End XCSwiftPackageProductDependency section */
""")


def tests():
    with Source("LumaViewTests/LumaViewCoreTests.swift") as s:
        remove_update_tests(s)
        s.replace("UpdateChecker(defaults: preferences)", "UpdateChecker()")
        s.replace('copyText, "LumaView ', f'copyText, "{APP} ', None)
        s.replace('"LumaView " + versionNumber', f'"{APP} " + versionNumber')
        s.replace(f"https://{UPSTREAM_OWNER}.github.io/LumaView/", WEBSITE, None)
        s.replace(f'"https://github.com/{UPSTREAM_OWNER}"', f'"{DEVELOPER}"', None)
        s.replace(f'"https://github.com/{UPSTREAM}', f'"https://github.com/{REPOSITORY}', None)
        # The page and its status differ enough only in the light appearance.
        s.replace("""        window.contentView = host
        defer { window.close(); browser.suspendCanvasRendering() }
        var uncoveredPageColor""", """        window.contentView = host
        window.appearance = NSAppearance(named: .aqua)
        defer { window.close(); browser.suspendCanvasRendering() }
        var uncoveredPageColor""")
    with Source("LumaViewUITests/LumaViewLaunchTests.swift") as s:
        s.replace('menuBarItems["LumaView"]', f'menuBarItems["{APP}"]', None)
        s.replace('"About LumaView"', f'"About {APP}"', None)
        s.replace('"LumaView " +', f'"{APP} " +')


def remove_update_tests(source):
    """GlimView has its own UpdateChecker, so the tests of LumaView's checker go."""
    test = re.compile(r"(?:    @MainActor\n)?    func test\w+\(\)[^\n]*\{\n.*?\n    \}\n\n?", re.S)
    own = lambda body: "GitHubRelease(" in body or "checkForUpdate(" in body
    removed = [match.group() for match in test.finditer(source.text) if own(match.group())]
    if not removed:
        source.fail("no tests of the update checker found")
    source.text = test.sub(lambda match: "" if own(match.group()) else match.group(), source.text)


def repository_files():
    with Source(".gitignore") as s:
        s.text = s.text.rstrip("\n") + "\n.firebase/\n"
    with Source(".github/CODEOWNERS") as s:
        s.replace(f"@{UPSTREAM_OWNER}", f"@{OWNER}")
    with Source(".github/ISSUE_TEMPLATE/config.yml") as s:
        s.replace(f"https://github.com/{UPSTREAM}/", f"https://github.com/{REPOSITORY}/", 2)
    with Source("CODE_OF_CONDUCT.md") as s:
        s.replace(UPSTREAM_OWNER, OWNER, None)
    with Source("docs/README.md") as s:
        s.replace("# LumaView documentation\n", f"""# LumaView documentation

> These guides come from LumaView. How {APP} differs, updates itself and is released: [glimview/AKTUALIZACJA.md](../glimview/AKTUALIZACJA.md) (in Polish).
""")
        s.replace_pattern(r"\nProduct documentation: .*\n", "", 1)


def check_names():
    """LumaView may add a new text with its own name or address."""
    allowed = re.compile(r'com\.lumaview\.|LUMAVIEW_|case lumaView = "LumaView"')
    found = []
    for path in sorted((ROOT / "LumaView").glob("*.swift")):
        for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            for text in re.findall(r'"[^"]*"', line):
                if re.search(rf"lumaview|{UPSTREAM_OWNER}", text, re.I) and not allowed.search(line):
                    found.append(f"{path.relative_to(ROOT)}:{number}: {text}")
    if found:
        sys.exit("rebrand.py: texts still name LumaView:\n" + "\n".join(found))


own_files()
app_name()
updates()
licenses()
project()
tests()
repository_files()
check_names()
