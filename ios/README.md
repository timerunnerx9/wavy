# Intonation Practice — native iOS app

A SwiftUI app that wraps the Intonation Practice web app in a WKWebView.
The web files are bundled inside the app (IntonationPractice/Web/), so it
works completely offline. It is a plain .xcodeproj: no CocoaPods, Swift
Package Manager, or XcodeGen needed.

## Layout

    intonation-ios/
    ├── README.md
    ├── IntonationPractice.xcodeproj/
    │   ├── project.pbxproj
    │   └── xcshareddata/xcschemes/IntonationPractice.xcscheme
    └── IntonationPractice/
        ├── IntonationPracticeApp.swift     # @main; sets AVAudioSession .playAndRecord + speaker
        ├── ContentView.swift
        ├── WebViewContainer.swift          # WKWebView, mic permission, navigation policy
        ├── LocalSchemeHandler.swift        # serves bundled files at app://intonation/...
        ├── Info.plist                      # NSMicrophoneUsageDescription, portrait, iPhone
        ├── Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
        └── Web/                            # copy of the web app (index.html, manifest, sw.js, icon.svg)

- Bundle ID: com.timerunnerx9.IntonationPractice (change it in target settings if needed)
- Deployment target: iOS 16.0, iPhone only, portrait only
- Display name: Intonation

## How it works

- Local loading: LocalSchemeHandler is registered for the custom scheme "app",
  and the web view loads app://intonation/index.html. The handler reads files
  from the Web folder inside the app bundle and returns them with the right
  MIME type. It blocks paths that try to escape the folder. getUserMedia has
  worked for pages loaded through custom schemes in WKWebView since iOS 14.5.
  The service worker only registers on https:, so it is skipped here, which is
  fine because the files are already local.
- Microphone: Info.plist contains NSMicrophoneUsageDescription, so iOS shows
  its own permission prompt the first time. The WKUIDelegate method
  requestMediaCapturePermissionFor grants microphone capture only to the app's
  own origin (app://intonation) and denies everything else, including the
  camera.
- Audio: allowsInlineMediaPlayback = true and
  mediaTypesRequiringUserActionForPlayback = []. The audio session is set to
  .playAndRecord with .defaultToSpeaker, so the model audio plays even when the
  silent switch is on.

## Open in Xcode

    cd ~/path/to/intonation-ios
    open IntonationPractice.xcodeproj

Then pick an iPhone simulator and press Run (⌘R).

## Build for the simulator from the command line

    cd ~/path/to/intonation-ios

    # List available simulators
    xcrun simctl list devices available

    # Build (no signing needed for the simulator)
    xcodebuild -project IntonationPractice.xcodeproj \
      -scheme IntonationPractice \
      -configuration Debug \
      -sdk iphonesimulator \
      -destination 'generic/platform=iOS Simulator' \
      -derivedDataPath build \
      CODE_SIGNING_ALLOWED=NO \
      build

    # Boot a simulator, install and launch
    xcrun simctl boot "iPhone 16" 2>/dev/null || true
    open -a Simulator
    xcrun simctl install booted build/Build/Products/Debug-iphonesimulator/IntonationPractice.app
    xcrun simctl launch booted com.timerunnerx9.IntonationPractice

Use whatever simulator name "simctl list" shows instead of "iPhone 16".
The simulator can use the Mac's microphone for recording. Grant microphone
access when iOS asks.

If xcodebuild says it needs Xcode, or points at the Command Line Tools, run:

    sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
    sudo xcodebuild -runFirstLaunch

The first launch may also need an iOS simulator runtime, which you can add in
Xcode → Settings → Components.

## Run on a real iPhone

1. Connect the iPhone with a cable and tap Trust on the phone.
2. In Xcode, open the IntonationPractice target → Signing & Capabilities.
   Check "Automatically manage signing" and choose your Apple ID under Team.
   To add an Apple ID, go to Xcode → Settings → Accounts → "+". A free Apple
   ID works.
3. If Xcode says the bundle ID is unavailable, change
   PRODUCT_BUNDLE_IDENTIFIER to something unique.
4. On the iPhone, turn on Developer Mode (Settings → Privacy & Security →
   Developer Mode) if asked, then restart.
5. Choose your iPhone as the run destination and press Run (⌘R).
6. The first time, iOS may refuse to open the app until you trust the
   developer: Settings → General → VPN & Device Management → your Apple ID →
   Trust.

With a free Apple ID, the app stops launching after 7 days and has to be
rebuilt and reinstalled from Xcode. A paid Apple Developer account ($99/year)
allows longer installs and TestFlight.

Command-line equivalent, once the team is set:

    xcodebuild -project IntonationPractice.xcodeproj -scheme IntonationPractice \
      -destination 'generic/platform=iOS' -allowProvisioningUpdates \
      DEVELOPMENT_TEAM=YOURTEAMID build

## Updating the web content

Replace the files in IntonationPractice/Web/ with a new build of the site and
rebuild. Web is added as a folder reference, so any new files you put in that
folder are bundled automatically.
