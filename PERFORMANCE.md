# FontBat performance audit

## Scope and evidence

This was a static review of the app, keyboard extension, widget extension and shared code, followed by implementation and build verification. The findings identify work visible in the source. They do not establish which path caused a particular dropped frame. No tests were written or run. The app and simulator were never launched. No runtime profiling took place.

The app retains its feature-based MVVM, repository actors, dependency injection and coordinator. No project settings, target memberships, third-party dependencies, asset files or image export formats changed.

## Findings and changes

| Area | Previous implementation and source of work | Current implementation |
| --- | --- | --- |
| Fonts input | The entire screen observed one object. Each keystroke invalidated filters, buttons, copy feedback and preview rows. Each row transformed the full input synchronously in its SwiftUI body. | The field publishes immediately. Input, catalog, preview results and action feedback have separate observation. The catalog only observes filters and preferred style. The action controls observe enabled state and copy feedback. |
| Preview generation | Rendering and tap actions independently repeated transformations. | A serial renderer actor produces one snapshot outside the main actor. Superseded work is cancelled, checked during transformation and checked again before publication. Only the latest result is retained alongside a fixed sample. Copy and share reuse matching results or request the selected style for the text captured at the tap. |
| Unicode | The engine already precomputed scalar mappings. The output loop still constructed scalar views for each mapped character and did repeated work for single keyboard keys. | Tables now contain reusable ASCII strings, including unchanged entries. Single-byte input takes a direct lookup. Longer input reserves output capacity and processes whole graphemes. The single-scalar guard preserves combining sequences and emoji. Cache matching uses UTF-8 equality so canonically equivalent inputs retain their own representations. |
| Keyboard | Shift, caps lock, one-shot Shift reset, layout changes and style selection rebuilt stacks, buttons, handlers, fonts and constraints. The globe setter also refreshed every row on appearance. | The panel builds one set of controls and constraints. Layouts reuse key slots and hide unused positions. Shift changes letter titles and the Shift indicator. Caps lock activation changes only the indicator if case is unchanged. A style change prepares both cases and updates the affected keys. The globe updates independently. |
| Keyboard appearance | Each button constructed a font. A name, image or color change could repaint the entire keyboard. The preview rebound insertion and deletion closures as sample text changed. | Three font sizes are cached per active face. The panel compares appearance fields and changes the background, photo, style and key styling independently. Preview insertion and deletion closures are installed when the UIKit view is created. |
| Keyboard lifecycle | Repeat deletion could retain the panel across sleeps. Photo loading used a detached child that outlived cancellation of its caller. | The repeat task uses weak references and exits on cancellation. Release, drag exit, keyboard disappearance, layout change and teardown stop repeat deletion. The panel tracks the actual background decode task and cancels it on replacement or teardown. |
| Artwork | Catalogs used lazy grids and a thumbnail cache already. Crop slider changes were part of the image task identifier, causing new crop requests and bitmap creation during dragging. Detail views requested thumbnails. | Source identity and resolution control loading. A crop uses a display transform over a single decoded original. Wallpaper and individual icon detail load the original. Catalogs retain their downsampled assets. Original export copies the source and cropped export uses the original pixels with lossless PNG output. |
| Widget photos | Each preview decoded the same bytes independently, including repeat visits to the same design. | The injected artwork actor shares prepared images with catalog thumbnails in a cost-limited cache. Lock Screen previews skip background loading. WidgetKit retains one prepared design and image per extension process for repeated snapshot and timeline requests. |
| Widget rendering | Every preview used a minute schedule, including static content. New template UUIDs and deadlines were generated during rendering. The calendar fetched weekday symbols for each header cell. | Static previews render without scheduled ticks. Template preview values are stable. Actual new designs receive fresh IDs when opened. Equatable previews ignore name-only changes. Background rendering is isolated from content changes. Clock and date fonts are reusable values. The calendar reads weekday symbols once per grid. |
| Navigation | The root observed all tab paths and the full keyboard model. Route hashing included image data and nested designs. | Each tab owns observable path state. A small observer synchronizes preferred style. Home observes keyboard and selected-theme state in separate subviews. Route payloads hash by stable ID with full value equality preserved. |
| Persistence | The keyboard could reload the same local library. App startup republished identical shared files. The extension decoded the same snapshot on every appearance. | Successful initial loads are guarded. Shared snapshots use deterministic encoding and skip identical writes. Readers check file identity, modification time and size before reuse. Missing or unreadable shared storage still falls back to bundled defaults. |
| Widget refresh | The repository requested reloads during initial synchronization even if files matched. Opening a battery preview could publish and reload. | Shared design and index writes trigger reloads only on actual changes. Battery previews stay local. Repeated unchanged readings within one minute are coalesced. Existing WidgetKit scheduling and manual save boundaries remain in place. |

## Implementation boundaries

- Input is never debounced. Only preview work above 512 UTF-8 bytes has a 40 ms delay. These are implementation choices pending profiling. A cancelled long transformation checks cancellation every 256 graphemes and the actor rejects incomplete batches.
- The font cache holds a single full-text result set and the fixed sample. It does not grow with typing history. There is no input length limit. Large pastes can still occupy significant memory.
- The artwork cache uses a 24 MiB cost limit and 96-entry limit. Decoded pixel storage and widget source bytes count toward its cost. NSCache limits are advisory. A full-size image above the limit is held by the detail view only. Temporary crop files are removed after Photos completion or the share activity callback.
- The keyboard keeps only the current theme image, one alphabet's case pairs, its prepared controls and the active face's fonts. Keystrokes use the current key title and the host text proxy. No storage access is required on the typing path.
- Widget editors keep changes in memory until Save. The app still encodes the whole local library on committed changes. The extension reads the lightweight index and selected design rather than loading the entire local library. Timeline entries share the prepared image reference.
- App-owned models and repositories are created at the composition root, outside the tab bodies. No additional persistent observers, timers or polling loops were introduced. User-initiated saves remain finite tasks so a navigation change does not interrupt a committed write.

## Modified files

- `App/` `AppCoordinator.swift`, `FontBatApp.swift`
- `Core/Shared/` `KeyboardPanel.swift`, `SharedStorage.swift`, `TextStyle.swift`
- `Core/WidgetRendering/` `WidgetArtwork.swift`
- `Data/DataSources/` `ArtworkStore.swift`
- `Data/` `LocalThemeRepository.swift`
- `Data/Repositories/` `LocalPersonalRepository.swift`
- `Domain/` `KeyboardTheme.swift`
- `Domain/Models/` `Theme.swift`, `WidgetDesign.swift`
- `Features/Fonts/` `FontsModel.swift`, `FontsView.swift`
- `Features/Home/` `HomeView.swift`
- `Features/Icons/` `IconView.swift`
- `Features/Keyboard/` `KeyboardModel.swift`, `KeyboardPreview.swift`, `KeyboardView.swift`
- `Features/Themes/` `ThemeDetail.swift`, `ThemesView.swift`
- `Features/Wallpapers/` `ArtworkModel.swift`, `WallpaperView.swift`
- `Features/Widgets/` `PersonalModel.swift`, `WidgetEditor.swift`, `WidgetView.swift`
- `KeyboardExtension/` `KeyboardController.swift`
- `WidgetExtension/Configuration/` `DesignIntent.swift`
- `WidgetExtension/Entries/` `DesignEntry.swift`
- `WidgetExtension/Providers/` `DesignProvider.swift`

This report is the only new file. The workspace did not contain Git metadata. The inventory reflects the files edited during this audit.

## Build verification

Xcode 27.2 (27B52), Swift 6, iOS 17.0 deployment target. Signing was disabled. The shared FontBat scheme builds FontBat, FontBatKeyboard and FontBatWidgets.

```sh
xcodebuild -project FontBat.xcodeproj -scheme FontBat -destination 'generic/platform=iOS Simulator' -derivedDataPath /private/tmp/FontBatSim -configuration Debug CODE_SIGNING_ALLOWED=NO CLANG_MODULE_CACHE_PATH=/private/tmp/FontBatModules SWIFT_MODULE_CACHE_PATH=/private/tmp/FontBatModules ONLY_ACTIVE_ARCH=NO build

xcodebuild -project FontBat.xcodeproj -scheme FontBat -destination 'generic/platform=iOS' -derivedDataPath /private/tmp/FontBatDevice -configuration Debug CODE_SIGNING_ALLOWED=NO CLANG_MODULE_CACHE_PATH=/private/tmp/FontBatModules SWIFT_MODULE_CACHE_PATH=/private/tmp/FontBatModules ONLY_ACTIVE_ARCH=NO build

xcodebuild -project FontBat.xcodeproj -scheme FontBat -destination 'generic/platform=iOS' -derivedDataPath /private/tmp/FontBatDevice -configuration Release CODE_SIGNING_ALLOWED=NO CLANG_MODULE_CACHE_PATH=/private/tmp/FontBatModules SWIFT_MODULE_CACHE_PATH=/private/tmp/FontBatModules ONLY_ACTIVE_ARCH=NO build
```

| Configuration | Result | App and embedded extensions |
| --- | --- | --- |
| Simulator Debug | BUILD SUCCEEDED | arm64 and x86_64 |
| Generic iOS Debug | BUILD SUCCEEDED | arm64 |
| Generic iOS Release | BUILD SUCCEEDED | arm64, optimized with whole-module compilation |

All three builds exited with status zero. Bundle inspection confirmed the three identifiers, deployment targets, extension executables, widget App Intent metadata and byte-for-byte matches for all 72 original artwork files. The build sandbox could not connect to CoreSimulator services. Generic SDK builds succeeded. Xcode reported skipped App Intents extraction for the keyboard target, which has no App Intents dependency. The widget target produced its metadata in every configuration.

## Remaining risks and future profiling

1. **Fonts and SwiftUI layout** — Use Instruments Time Profiler, SwiftUI and Animation Hitches with long pastes, rapid typing, deletion, Vietnamese input, emoji, combining marks and immediate copy/share. Inspect text layout cost separately from conversion. Verify that cancelled work never replaces the current preview. Review the 512-byte threshold and 40 ms delay on hardware.
2. **Keyboard extension** — Profile first appearance, Shift, caps lock, rapid layout switches, style changes and held delete in multiple host apps. Check Auto Layout, first-use resource costs, repeat cancellation and extension memory under pressure. Validate typing without Full Access and missing App Group data.
3. **Artwork and scrolling** — Use Allocations, VM Tracker and Core Animation to examine full-resolution detail transitions, repeated crop gestures, cache eviction and high-density devices. Verify that temporary exports are released after sharing and that crop positioning matches exported pixels.
4. **Widgets** — Inspect editing, multiple simultaneous instances and timeline delivery on iOS 17 and later. Confirm the system's update budgets, data freshness, image retention and behavior when shared files change or become unavailable. A one-entry cache may miss when different designs alternate.
5. **Storage and navigation** — Use File Activity and SwiftUI invalidation traces with large saved libraries, repeated foregrounding, tab changes and sheet transitions. The whole-library JSON encoding on explicit save, shared-file comparison on cold start and observable library updates remain possible costs. Validate signed App Group access and extension lifecycles on physical devices.

No FPS, latency, memory savings or runtime improvement measurements are available. Build success establishes compilation and packaging only.
