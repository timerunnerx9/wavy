# Wavy

Wavy is an English intonation practice app. Play a model sentence, record yourself, and compare your pitch curve and sound wave with the model.

The mobile web app is live at <https://intonation-practice-timerunnerx9s-projects.vercel.app/>.

## Folder layout

- `web/` — the deployed mobile web app. `index.html` is a self-contained page (HTML, CSS, and JavaScript) with the model audio and pitch curves embedded, plus `manifest.webmanifest`, `sw.js`, and `icon.svg`. Build sources are `template.html`, `build.py`, `models.json`, `sentences.json`, `contour.py`, and `pitch.py`.
- `ios/` — a SwiftUI Xcode project (`IntonationPractice.xcodeproj`) that wraps the same web app in a WKWebView. The web files are bundled for offline use, and the app asks for microphone permission so you can record.

## Rebuild the web page

`web/index.html` is generated, not hand-written.

1. `web/contour.py` reads `sentences.json`, tracks pitch in each model WAV with `web/pitch.py`, and writes contours and MP3 paths into `models.json`.
2. `web/build.py` base64-encodes those MP3s, injects the JSON into `template.html` (replacing `/*__MODELS__*/[]`), and writes the finished page.

Both scripts still use the absolute paths from the machine that built this page (`/workspace/intonation-app/`), and they expect the original model WAV and MP3 files, which are already embedded in `index.html`. Point the paths at this `web/` folder and at those recordings before running them. `contour.py` and `pitch.py` need Python 3 and NumPy.

```bash
python3 web/contour.py
python3 web/build.py
```

`build.py` writes `site/index.html` and `intonation-practice.html` next to the inputs. Copy the new page, manifest, service worker, and icon into `web/` and into `ios/IntonationPractice/Web/` so the site and the iOS app stay in sync. The iOS `Web` folder is a folder reference, so new files there are bundled on the next Xcode build.

## Open the iOS project

The iOS project has not been built with Xcode yet. On a Mac with Xcode installed:

```bash
cd ios
open IntonationPractice.xcodeproj
```

Choose an iPhone simulator and press Run (⌘R). The app targets iOS 16, iPhone only, portrait only. The bundle ID is `com.timerunnerx9.IntonationPractice` and the display name is Intonation. See `ios/README.md` for a command-line simulator build and for installing on a real iPhone.
