# FontBat Phase 1 completion report

Both Debug builds passed with Xcode 27.2 (27B52), Swift 6 and an iOS 17.0 deployment target. Each build produced the app and its embedded native keyboard extension. Verification covered compilation, linking, resources and bundle configuration. No tests were created or run. Neither the app nor the simulator was launched.

## Implemented features

- Home links to Fonts, Keyboard and the installation guide. The guide explains manual setup, switching, styling, theme synchronization and privacy.
- Fonts provides real-time previews, search, categories, copy, native sharing, symbols and kaomoji. The catalog has plain text, bold, italic, monospace, cursive, Gothic, double-struck, circled, full-width, hearts and stars. The engine substitutes supported single ASCII scalars and preserves other grapheme clusters, including Vietnamese diacritics, combining sequences and emoji. Unicode styles change the text itself. The iOS system font stays the same.
- The UIKit keyboard offers alphabet, number, punctuation and special-symbol layouts, Shift, double-tap caps lock, space, return, delete with hold-to-repeat, system keyboard switching and a scrollable style selector. It inserts the displayed characters via the host text document proxy. It has no keystroke logging, storage or network path.
- Keyboard includes six bundled themes across three categories, a saved-themes category, an interactive preview and a default Unicode style selector. The preview and extension use the same UIKit panel. The editor supports background and key colors, Photos images, special-key colors, typeface, corner radius, border width and light or dark appearance. Saving applies the theme. Users can edit, duplicate and delete saved themes.
- The local repository writes the theme library atomically to Application Support. It publishes the active theme and style to the App Group when available. The extension reads the snapshot on appearance and falls back to bundled defaults when it cannot read it. Keyboard-side style changes are session-local. The app shows a notice if publishing fails.

## Architecture and files

The starting directory was empty. All files below were created for this project. No existing source, identifiers or project settings were modified.

| Location | Files and responsibilities |
| --- | --- |
| App | FontBatApp.swift contains the SwiftUI entry point, dependency container and root tabs. AppCoordinator.swift owns typed routes, tab selection and sheets. |
| Features/Home | HomeView.swift contains the home and installation guide views. |
| Features/Fonts | FontsModel.swift holds generator state and actions. FontsView.swift renders the catalog and share sheet. |
| Features/Keyboard | KeyboardModel.swift coordinates theme selection and persistence. KeyboardView.swift, KeyboardPreview.swift and ThemeEditor.swift provide the catalog, preview and editor. |
| Domain | KeyboardTheme.swift defines theme values, bundled presets and preferences. ThemeRepository.swift defines the library and repository protocol. |
| Data | LocalThemeRepository.swift implements the repository as a Swift actor. |
| Core/Shared | TextStyle.swift, KeyboardPanel.swift and SharedStorage.swift compile into both targets alongside Domain. |
| Core/DesignSystem | Design.swift supplies the accent and reusable category selector. |
| KeyboardExtension | KeyboardController.swift connects UIInputViewController to the panel, host and shared preferences. |
| Resources | Keyboard.plist, FontBat.entitlements, Assets.xcassets/Contents.json and Assets.xcassets/AppIcon.appiconset/{Contents.json, Icon.png} provide extension configuration, App Group entitlement and original icon. |
| Project | project.yml and FontBat.xcodeproj contain the XcodeGen definition, project.pbxproj, workspace metadata and shared FontBat scheme. |

The UI uses feature-based MVVM with main-actor observable models. The app composition root injects the repository and presentation dependencies. The app and extension are separate targets with shared source membership and no third-party runtime dependencies.

## Build commands and results

```sh
xcodebuild -project FontBat.xcodeproj -scheme FontBat -destination 'generic/platform=iOS Simulator' -derivedDataPath /private/tmp/FontBatSim -configuration Debug CODE_SIGNING_ALLOWED=NO CLANG_MODULE_CACHE_PATH=/private/tmp/FontBatModules SWIFT_MODULE_CACHE_PATH=/private/tmp/FontBatModules ONLY_ACTIVE_ARCH=NO build

xcodebuild -project FontBat.xcodeproj -scheme FontBat -destination 'generic/platform=iOS' -derivedDataPath /private/tmp/FontBatDevice -configuration Debug CODE_SIGNING_ALLOWED=NO CLANG_MODULE_CACHE_PATH=/private/tmp/FontBatModules SWIFT_MODULE_CACHE_PATH=/private/tmp/FontBatModules ONLY_ACTIVE_ARCH=NO build
```

| Destination | Result | Architectures |
| --- | --- | --- |
| Generic iOS Simulator | BUILD SUCCEEDED | arm64 and x86_64 |
| Generic iOS device | BUILD SUCCEEDED | arm64 |

Both products contain Assets.car and PlugIns/FontBatKeyboard.appex. The built extension plists specify com.apple.keyboard-service, FontBatKeyboard.KeyboardController, ASCII capability and RequestsOpenAccess set to false. The simulator service was unavailable in the build sandbox. Generic SDK compilation succeeded. Xcode skipped App Intents metadata extraction because neither target uses that framework.

## Remaining work and platform limits

- The new identifiers are com.linhpq.FontBat and com.linhpq.FontBat.Keyboard. Both targets declare group.com.linhpq.FontBat. Before installing on a device, select a development team and provision both identifiers and the group. Signing and entitlement access remain unverified.
- Apple permits read-only access to the shared container without Full Access. FontBat requests no Full Access. The app writes the preferences and the extension reads them. [Apple keyboard access guidance](https://developer.apple.com/documentation/uikit/configuring-open-access-for-a-custom-keyboard)
- iOS may replace the keyboard in secure and phone-number fields. Host apps can disable third-party keyboards. Glyph coverage depends on the receiving app. [Apple custom keyboard guide](https://developer.apple.com/library/archive/documentation/General/Conceptual/ExtensibilityPG/CustomKeyboard.html)
- Device validation remains necessary for manual installation, keyboard switching, key interactions, layout on iPhone and iPad, host insertion and deletion, offline fallback, App Group synchronization, photo import, memory use, clipboard and sharing. Check Vietnamese and emoji rendering in receiving apps.

## Phase 2 readiness

The project is ready for feature development. Widgets, Wallpapers, Icons and Themes can add feature folders, repository protocols and composition-root registrations. A widget extension can reuse the shared models and App Group configuration. Phase 1 remains pending signed device validation before release.
