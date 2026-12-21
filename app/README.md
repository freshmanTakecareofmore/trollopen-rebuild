# TrollOpenRebuild

Independent SwiftUI recreation for iOS 15+. The Xcode project is generated from `project.yml`.

## Build on macOS

Install Xcode and XcodeGen, then run from `app/`:

```sh
brew install xcodegen
xcodegen generate
xcodebuild -project TrollOpenRebuild.xcodeproj -scheme TrollOpenRebuild -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO
```

GitHub Actions runs the same build on macos-15 and uploads `TrollOpenRebuild-unsigned-ipa`. Download it from the completed workflow's Artifacts section. The archive is unsigned; ordinary iPhones require signing with a valid Apple development/distribution certificate and provisioning profile (for example, through Xcode or an authorized signing service) before installation.

App links use public `UIApplication.open` URL handling. Private LaunchServices workspace APIs are deliberately not called.

## Features

- `Sources/RadialMenu.swift`: circular/fan shortcut menu. Tap the center button to open, or press the center and drag toward an entry and release to launch it (haptic feedback, highlighted sector, spring animation, dashed ring).
- `Sources/TranslationService.swift`: real translation through the free MyMemory public API (`https://api.mymemory.translated.net/get`, no API key). Source/target language pickers, swap button, loading state and error messages. Needs network access; free quota is limited per IP (~5,000 characters/day).
- `Sources/FeatureServices.swift`: Vision OCR on a picked photo, storage capacity summary, screenshot guidance.
- `Sources/LicenseService.swift`: local demo license code (SHA-256 based), no server involved.
- `Assets.xcassets`: generated 1024×1024 app icon (`AppIcon`) and accent color.
