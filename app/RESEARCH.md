# Research notes

## Scope and observations

The supplied brief identifies the original as an arm64 iOS app, iOS 15+, bundle ID `com.charlieleung.TrollOpen`, with a floating radial launcher, app shortcuts, screenshot/OCR/translation/storage tools, and a license screen. The original bundle and executable were not independently inspected in this pass because local shell startup was denied by the environment. This implementation is an independent rewrite based on the brief, not copied source or assets.

Private `LSApplicationWorkspace` access is unavailable to ordinary App Store apps and is intentionally omitted. Opening URLs uses public `UIApplication.open`. Translation uses a local placeholder because a stable public system translation API is not assumed for the iOS 15 deployment target. Screenshot capture of other apps is restricted by iOS; this app offers the system screenshot guidance and Photos selection for OCR.

## Feature mapping

| Original behavior | Rewrite location | Status |
|---|---|---|
| Floating/radial shortcuts and gesture | `RadialMenu`, `HomeView`, `AppStore` | Implemented: center tap toggles, drag from center steers and highlights an entry, release to select, haptics + spring animation; cannot float above other apps |
| Manage app list, search, reorder/delete | `HomeView`, `Models`, `AppStore` | Implemented; URLs are user supplied and app icons use SF Symbols |
| Launch selected app | `AppStore.open` | Public URL opening; arbitrary installed apps may not be launchable |
| Screenshot entry | `HomeView` | Guidance only; system-level screenshot capture is unavailable to a normal app |
| OCR | `FeatureServices.recognize` | Implemented with Vision on a user-selected photo |
| Translation | `TranslationService` | Implemented with the free MyMemory public API (no key, network required, per-IP quota); not the original paid API |
| Storage | `FeatureServices.storageSummary` | Available volume capacity estimate |
| Local authorization | `LicenseService` | Demo checksum only; not cryptographic authorization and contains no real key |
| App icon / accent color | `Assets.xcassets` | Generated 1024×1024 icon, no original artwork reused |

No Xcode build was run on this Windows host. Swift and workflow syntax were reviewed by inspection only.
