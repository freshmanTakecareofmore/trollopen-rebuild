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
