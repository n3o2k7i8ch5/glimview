<p align="center">
  <img src="glimview/assets/icon-1024.png" width="128" alt="GlimView icon">
</p>

<h1 align="center">GlimView</h1>

<p align="center">
  Open one photo, browse the whole folder with the arrow keys.<br>
  <a href="https://glimview.web.app/"><b>glimview.web.app</b></a> · <a href="https://github.com/n3o2k7i8ch5/glimview/releases/latest"><b>Download</b></a>
</p>

<p align="center">
  <img src="glimview/site/public/assets/window-1.webp" width="720" alt="A mountain landscape open in GlimView">
</p>

GlimView is a free, light photo viewer for macOS. Open a photo from Finder and press `←` or `→` to see the rest of its folder. There is nothing to import.

## Features

- Zoom, move around, rotate and print. Rotation changes only the view, never the file.
- Photo details: camera, lens, exposure time, aperture, ISO and focal length.
- Separate windows for comparing photos, each with its own zoom and folder.
- Animated GIF and WebP, and PDF pages with `↑` and `↓`.
- Light and dark appearance.
- No account, telemetry or uploads. The app only checks whether a new version is out.
- English, Chinese, French, Russian, Spanish, Japanese and Korean.

## Formats

- **Everyday files:** JPEG, PNG, HEIC, GIF, WebP, TIFF, PSD, BMP, PDF, and the preview stored in a Sketch document.
- **Camera RAW:** CR2, CR3, NEF, ARW, RAF, DNG, ORF, RW2 and others that macOS can read. This depends on the camera and the macOS version.
- **Newer formats:** AVIF on macOS 13 or later, JPEG XL on macOS 14 or later.

## Installation

GlimView needs macOS 12 or later, on Apple silicon or Intel.

1. Download the DMG from [the latest release](https://github.com/n3o2k7i8ch5/glimview/releases/latest) and drag GlimView to Applications.
2. In Finder, Control-click a photo and choose **Open With → GlimView**.
3. To open photos with a double-click, go to **Settings → Default Applications**, select the formats and choose **Set as default**.

The app is signed and notarized by Apple. It tells you when a new version is out and installs it when you agree. Versions up to 1.3.12 can't do that yet: quit GlimView and drag the new version to Applications. To remove the app, move it to the Trash.

## Shortcuts

| Action | Shortcut |
| --- | --- |
| Previous or next photo | `←` / `→` |
| Zoom in or out | `⌘ +` / `⌘ -` |
| Fit to the window | `⌘ 0` |
| Rotate left or right | `⌘ [` / `⌘ ]` |
| Photo details | `⌘ I` |
| Keep the details visible | `⌃ ⌘ I` |
| Open | `⌘ O` |
| Open in new windows | `⌘ ⇧ O` |
| Previous or next PDF page | `↑` / `↓` |
| Print | `⌘ P` |
| Move to the Trash | `Delete` |

## Building

Open `LumaView.xcodeproj` in Xcode, select the LumaView scheme and press `⌘R`. Before a pull request, run `./Scripts/validate-project.sh`.

The source is LumaView with the changes from the [`glimview`](glimview) folder applied by a script. Edit only that folder: everything else is generated. [How it works](glimview/AKTUALIZACJA.md) (in Polish).

Found a problem? [Report it](https://github.com/n3o2k7i8ch5/glimview/issues) or write to daniwan.apps@gmail.com.

## License

[MIT](LICENSE). GlimView is based on [LumaView](https://github.com/ixiehao/LumaView), © 2026 LumaView contributors, and the source code keeps its original names. Icons are credited in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Photos on the website and in this file are from [Unsplash](https://unsplash.com/license).
