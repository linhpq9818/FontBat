# FontBat keyboard architecture and source review

## Outcome

The app and keyboard extension built for iOS Simulator Debug, generic iOS device Debug and generic iOS device Release. The keyboard now derives a preferred height from its own layout and current presentation context. It retains its UIKit controls, full-bounds background and theme persistence. No external keyboard library was added.

The persistent rounded gap has no confirmed cause from source inspection. The prior 248-point request was a confirmed sizing weakness. The refactor makes the requested size and the actual UIKit geometry independently observable. The three-stage reproduction still requires a device.

## Research evidence

The source references below identify the actual revision or branch inspected. A branch URL can change. For azooKey, Scribe and Tasty the accessible file views identified a branch but did not establish an immutable commit for the inspected file. I have kept those branch names rather than attributing their code to a release tag. The findings describe implementation patterns. FontBat's code and sizing decisions are independent.

### Apple UIKit

- **Configuring a custom keyboard interface**, “Adapt to different layouts” and “Keyboard types”. iOS supplies the width. The extension can request a height using Auto Layout on the controller's view. The article demonstrates reading the current keyboard type from the proxy around text-input changes. [Apple interface configuration](https://developer.apple.com/documentation/uikit/configuring-a-custom-keyboard-interface)
- **UIInputViewController**, `inputView`, `textDocumentProxy`, `needsInputModeSwitchKey` and `handleInputModeList(from:with:)`. The controller provides the keyboard interface. Face ID devices can display a system globe below the keyboard view. The extension should respect the switch-key flag and support width changes during presentation. [Controller](https://developer.apple.com/documentation/uikit/uiinputviewcontroller) · [Input view](https://developer.apple.com/documentation/uikit/uiinputviewcontroller/inputview) · [Custom keyboard guide](https://developer.apple.com/documentation/uikit/creating-a-custom-keyboard)
- **UIInputView**, `inputViewStyle` and `allowsSelfSizing`. Input-view styles can apply keyboard appearance effects. The default sizing path uses UIKit layout, while opting into self-sizing uses a fitting-size result. FontBat retains UIKit's supplied view and requests a preferred height using one constraint. [UIInputView](https://developer.apple.com/documentation/uikit/uiinputview) · [Self-sizing](https://developer.apple.com/documentation/uikit/uiinputview/allowsselfsizing)
- The app-owned drawing boundary is the controller's keyboard view. The extension cannot paint beyond it or change the system's outer container. System Dictation remains under iOS control. [Apple extension guide](https://developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/CustomKeyboard.html) · [Dictation key](https://developer.apple.com/documentation/uikit/uiinputviewcontroller/hasdictationkey)

### KeyboardKit

- **Current public package**, `main`, `Package.swift` declares the KeyboardKit binary target at **11.3.3** in the inspected manifest. The current public demo's `Demo/Keyboard/KeyboardViewController.swift` shows `viewWillSetupKeyboardKit()`, `viewWillSetupKeyboardView()` and `setupKeyboardView`. I did not inspect the binary implementation. The public release notes also describe background-related bottom padding in 11.3.2. [Manifest](https://github.com/KeyboardKit/KeyboardKit/blob/main/Package.swift) · [Demo](https://github.com/KeyboardKit/KeyboardKit/blob/main/Demo/Keyboard/KeyboardViewController.swift) · [Release notes](https://github.com/KeyboardKit/KeyboardKit/blob/main/RELEASE_NOTES.md)
- **Historical source**, tag **9.0.0**, `Sources/KeyboardKit/_Essentials/KeyboardInputViewController.swift`. `viewWillAppear` sets up the keyboard view and initial type, then syncs context. `viewDidLayoutSubviews` calls `state.keyboardContext.syncAfterLayout(with:)`. Trait changes initiate a context sync. The source also guards redundant keyboard type and case changes. The call site verifies the sync pattern. I could not inspect the separate `KeyboardContext+Sync.swift` implementation. [Controller source](https://github.com/KeyboardKit/KeyboardKit/blob/9.0.0/Sources/KeyboardKit/_Essentials/KeyboardInputViewController.swift)
- At the same tag, `_Essentials/KeyboardView.swift` uses the context to obtain layout configuration, reads geometry width, and separates edge insets, total layout height and background styling. `KeyboardInputViewController+Setup.swift` has an initial-width setup for its SwiftUI path. FontBat uses a UIKit layout and waits for its own bounds instead of assigning the screen width. [KeyboardView](https://github.com/KeyboardKit/KeyboardKit/blob/9.0.0/Sources/KeyboardKit/_Essentials/KeyboardView.swift) · [Setup](https://github.com/KeyboardKit/KeyboardKit/blob/9.0.0/Sources/KeyboardKit/_Essentials/KeyboardInputViewController%2BSetup.swift)

### azooKey

- **`main`**, `Keyboard/Display/KeyboardViewController.swift`. `loadView` calls super and uses a transparent root. `setupKeyboardView` reuses a hosting controller, attaches a child and references stored constraints. `viewWillAppear`, `viewDidAppear` and `viewDidLayoutSubviews` coordinate sizing. The layout callback compares the current size, orientation, safe area and reserved regions against the last values before calling `applySizeUpdate`. `setKeyboardHeight(to:)` updates a stored constraint. The controller also subscribes to interface-size changes. [Controller source](https://github.com/azooKey/azooKey/blob/main/Keyboard/Display/KeyboardViewController.swift)
- **`main`**, `AzooKeyCore/Sources/KeyboardViews/Design.swift`. `layoutMode(context:)` distinguishes narrow iPad layouts, and `keyboardHeight(context:upsideComponent:)` uses container width and orientation. `keyViewHeight` distributes the available body space across rows and spacing. FontBat adopts the context and row arithmetic independently. It keeps its opaque background and avoids parent-view sizing or forced parent layout. [Design source](https://github.com/azooKey/azooKey/blob/main/AzooKeyCore/Sources/KeyboardViews/Design.swift)

### Scribe-iOS

- **`main`**, `Keyboards/KeyboardsBase/KeyboardViewController.swift`. `loadInterface` instantiates the Keyboard nib. `updateViewConstraints` chooses a height using device and orientation, creates a constraint and sizes the keyboard view. `viewWillAppear` and `viewWillTransition(to:with:)` revisit sizing. `traitCollectionDidChange` handles appearance changes. Its `activateBtn` and `deactivateBtn` manage touch targets separately. The inspected sizing block adds a constraint on each call, so it is a useful comparison for why FontBat keeps one owned constraint. No source was copied from this GPL-3.0 project. [Controller source](https://github.com/scribe-org/Scribe-iOS/blob/main/Keyboards/KeyboardsBase/KeyboardViewController.swift) · [Repository](https://github.com/scribe-org/Scribe-iOS)

### Tasty Imitation Keyboard

- **`master`**, `Keyboard/KeyboardViewController.swift`, historical iOS 8-era implementation. `viewDidLayoutSubviews` compares `lastLayoutBounds` to derived bounds before calling `layoutKeys`. `viewWillAppear` chooses an orientation-specific height. `setHeight` creates a constraint once and updates its constant. The controller references `layout.keyPool` and calls `updateKeyAppearance` separately. The older `setupKludge` and manual frame placement are inappropriate for FontBat's current UIKit layout. The separate `KeyboardLayout.swift` implementation did not load, so the pool observation is limited to its controller call sites. [Controller source](https://github.com/archagon/tasty-imitation-keyboard/blob/master/Keyboard/KeyboardViewController.swift) · [Repository](https://github.com/archagon/tasty-imitation-keyboard)

### KeyboardExtensionKit

- **`main` README and release 0.0.3**, short commit `9e4f760`. The README documents a `KEKeyboardViewController` wrapper, `KEKeyboardViewProtocol`, `KEKeyboardModel`, `GlobeButton`, `ShiftButton` and `KERepeatableCommandButton`. The release lists rotation, device detection and App Group convenience support as incomplete. This documents responsibility boundaries, with no evidence for a height or corner workaround. [README](https://github.com/Kyome22/KeyboardExtensionKit) · [Release history](https://github.com/Kyome22/KeyboardExtensionKit/releases)
- **Source availability limitation.** The public directory listing returned a GitHub loading error. Direct file, tag and API requests were unavailable through the research tools. I could not verify the Swift implementation or its file paths. The comparison above is documentation-only for this project. [Source directory](https://github.com/Kyome22/KeyboardExtensionKit/tree/main/Sources/KeyboardExtensionKit)

## Sizing reports and the rounded edge

- **KeyboardKit #1041** reports launch-time height changes from a small view to full screen and then to the requested height. The maintainer closed the issue after reporting reduced context synchronization and redraws for 10.6. The thread does not establish a general UIKit fix. [Issue and maintainer response](https://github.com/KeyboardKit/KeyboardKit/issues/1041)
- **Apple Developer Forums 813579** reports a 268-point target and several transient heights. The author tried different constraint timing, self-sizing, intrinsic size and preferred content size. A later participant reported improvement on iOS 27. That is an individual observation. The thread supplies no documented way to control the outer keyboard container. [Forum thread](https://developer.apple.com/forums/thread/813579)
- These reports concern initial presentation and resizing. Neither establishes that a persistent rounded gap after a host transition comes from the extension. A host may grant bounds different from the requested size. FontBat must draw into those actual bounds. If the gap is outside the root's drawable region, it is system-owned. A visual gap inside otherwise correct frames needs further inspection of rendering and compositing on a device.

## FontBat audit and decisions

| Source | Confirmed finding before this change | Implementation and reason |
| --- | --- | --- |
| KeyboardExtension/KeyboardController.swift | `Self.keyboardHeight` always requested 248 points. `reconcileGeometry` recorded current bounds and insets and could reattach a root, but the height stayed constant. Both text and selection callbacks sampled all geometry. | `KeyboardContext` now captures the active root, bounds, safe area, scene orientation, idiom, vertical size class, interface style, input traits and Globe requirement. `refreshContext` updates one constraint when its constant or owner changes. The text callbacks check input traits first. Cursor movement alone no longer drives geometry work. |
| Core/Shared/KeyboardPanel.swift | The control stack already used safe-area anchors and flexible rows. Its spacing constants were independent of the controller's height. `KeyboardSurface` already installed full-bounds sibling views. | `KeyboardLayoutEngine` shares metrics with the panel and selector. The existing surface keeps responsibility for mounting the controls and opaque background. Both siblings fill the root. The selector and rows use the safe area once. |
| Core/Shared/FontStyleSelectorView.swift | The selector had a separate fixed height, intrinsic-width controls and a width-dependent scroll reveal. Its labels were independent of typing-key appearance. | The selector uses the engine's height metric. Its independent label rendering, scrolling and selection reuse remain in place. The stored width is only a scroll reveal guard. |
| Features/Keyboard/KeyboardPreview.swift | The preview imposed a second 248-point constant regardless of the proposed width. | The representable's `sizeThatFits` uses the same policy with the proposed width and the preview's traits. The preview has no system keyboard safe-area reservation. |
| Domain/KeyboardTheme.swift and Core/Shared/SharedStorage.swift | Serialized keyboard preferences already supported optional gradient and image data, key opacity and backward-compatible defaults. The storage abstraction already supports versioned snapshots. | The existing schema and App Group remain. The actor reader caches by file version. A missing or unreadable snapshot leaves the last valid active theme and session style in place. A successful change to the saved style supersedes a session override. |
| KeyboardPanel and KeyboardBackgroundView | Typing keys, selector controls, fonts and the prepared image were already reused. The backdrop's gradient was its backing layer and its photo used aspect fill. | Geometry changes reuse the existing controls and image. The gradient tracks its view and the photo fills its bounds. A different saved image is the only trigger for a new decode. Theme changes remain independent of sizing. |

### Before and after

**Before** — controller lifecycle and text callbacks → geometry comparison → fixed 248-point height request → full-bounds surface → safe-area control layout. The preview had its own fixed height.

**After** — presentation, layout, safe-area and trait events → current `KeyboardContext` → `KeyboardLayoutEngine` → one preferred-height constraint per active root → UIKit's granted bounds → existing `KeyboardSurface`, `KeyboardBackgroundView` and `KeyboardPanel`. The preview uses the same engine. The controller checks the proxy's type and appearance without retaining the proxy or document contents. A changed numeric input type selects the existing number layout. Repeated typing in the same field preserves manual layout choices.

The existing surface and background already cover the root and renderer responsibilities. A new root view, theme engine or dependency would duplicate those roles. The user's explicit keyboard theme continues to control key colors, opacity and dark appearance. The controller uses the host's requested appearance as context, without overriding the saved theme.

### Height policy

The measured source layout has four rows, three 6-point gaps, a 40-point selector, a 7-point selector-to-key gap and 6-point top and bottom padding. These total 77 points before row heights and vertical safe area. The old 248-point request therefore left 42.75 points per row with zero vertical insets.

The engine subtracts horizontal safe insets and two 5-point side margins from the supplied width. Its initial zero-width fallback uses 43-point rows. Regular phones and narrow iPad views use available width divided by 9, clamped to 38–47 points. Compact-height or landscape phones use width divided by 18, clamped to 32–36 points. iPads with at least 500 points of available width use width divided by 14, clamped to 46–56 points. The engine rounds the total up after adding the vertical safe area once. The requested height never uses the current height as a sizing input.

These are FontBat design choices based on the existing row proportions. They are not Apple-mandated values or measured device optima. The constraint has default-high priority so the host can override the request. UIKit lays out the full-bounds background and the safe-area content using the actual size. No system parent frame, corner mask or private API is involved.

## Files changed

- [KeyboardController.swift](KeyboardExtension/KeyboardController.swift) — context, lifecycle, height negotiation, input-trait handling, preference preservation and DEBUG diagnostics.
- [KeyboardPanel.swift](Core/Shared/KeyboardPanel.swift) — layout policy, shared constraint constants, attachment checks and input-type routing.
- [FontStyleSelectorView.swift](Core/Shared/FontStyleSelectorView.swift) — shared selector height.
- [KeyboardPreview.swift](Features/Keyboard/KeyboardPreview.swift) — proposed-width sizing.
- [KEYBOARD_ARCHITECTURE.md](KEYBOARD_ARCHITECTURE.md) — this report.

## Build verification

Xcode 27.2 (27B52), Swift 6, iOS 17 minimum. The existing FontBat scheme embeds the keyboard and widget extensions. Signing was disabled. All commands exited successfully. No tests were created or run, no simulator or app was launched, and no runtime profiling was performed.

```sh
xcodebuild -project FontBat.xcodeproj -scheme FontBat -destination 'generic/platform=iOS Simulator' -derivedDataPath /private/tmp/FontBatSim -configuration Debug CODE_SIGNING_ALLOWED=NO CLANG_MODULE_CACHE_PATH=/private/tmp/FontBatModules SWIFT_MODULE_CACHE_PATH=/private/tmp/FontBatModules ONLY_ACTIVE_ARCH=NO build

xcodebuild -project FontBat.xcodeproj -scheme FontBat -destination 'generic/platform=iOS' -derivedDataPath /private/tmp/FontBatDevice -configuration Debug CODE_SIGNING_ALLOWED=NO CLANG_MODULE_CACHE_PATH=/private/tmp/FontBatModules SWIFT_MODULE_CACHE_PATH=/private/tmp/FontBatModules ONLY_ACTIVE_ARCH=NO build

xcodebuild -project FontBat.xcodeproj -scheme FontBat -destination 'generic/platform=iOS' -derivedDataPath /private/tmp/FontBatDevice -configuration Release CODE_SIGNING_ALLOWED=NO CLANG_MODULE_CACHE_PATH=/private/tmp/FontBatModules SWIFT_MODULE_CACHE_PATH=/private/tmp/FontBatModules ONLY_ACTIVE_ARCH=NO build
```

| Destination | Result | App and embedded keyboard |
| --- | --- | --- |
| iOS Simulator Debug | BUILD SUCCEEDED | x86_64 and arm64 |
| Generic iOS device Debug | BUILD SUCCEEDED | arm64 |
| Generic iOS device Release | BUILD SUCCEEDED | arm64 |

Bundle inspection confirmed com.linhpq.FontBat and com.linhpq.FontBat.Keyboard, iOS 17.0 minimum and the listed architectures. The KeyboardGeometry diagnostic category was present in both Debug binaries and absent in Release. Xcode reported skipped App Intent metadata extraction for the keyboard, which does not link AppIntents. Simulator service access was unavailable in the sandbox, but generic simulator compilation succeeded.

## Pending manual validation

1. On a signed device, activate the same theme in FontBat, App Library search and FontBat again. Filter Console for subsystem com.linhpq.FontBat.Keyboard and category KeyboardGeometry. Correlate the three appearances by controller ID, presentation number and root revision. A new controller starts a new sequence.
2. Compare the last layout or didAppear record for each stage. Check the requested `height` against the actual `root` bounds and compare `panel` and `background` frames with the root. The `photo` frame is in local background coordinates. Check safe-area changes and host appearance. No keystrokes or document contents are logged.
3. Check portrait and landscape on iPhone, docked and floating iPad, and host transitions with different keyboard types. Confirm stable sizing after presentation and no unnecessary layout activity during normal typing. Confirm the Globe remains available where iOS requires it.
4. Validate the selected Unicode style, shift and caps lock, numeric and symbol switching, long-press deletion, photo and gradient backgrounds, key opacity and the fallback after a temporary shared-storage failure.
5. Capture the gap relative to the extension's drawable boundary. A gap outside the application-owned bounds cannot be filled through supported extension APIs. A gap inside those bounds requires visual inspection alongside the settled geometry logs. A successful build alone cannot establish the visual outcome.
