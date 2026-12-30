# FontBat completion report

## Build status

Both phases are implemented in the same native iOS project. The final Debug builds succeeded for the generic iOS Simulator and generic iOS device with signing disabled. The app embeds both extensions. Verification covered compilation, linking, target settings, generated metadata and packaged resources. No test targets were added, no tests were created or run, and neither the app nor a simulator was launched.

## Feature checklist

The following features have implementation code in the successfully built targets. Runtime validation remains pending.

### Phase 1

- [x] SwiftUI home, typed navigation, coordinator-managed sheets, dependency injection, shared design controls and feature view models.
- [x] Real-time Unicode generator with plain, bold, italic, monospace, cursive, Gothic, double-struck, circled, full-width, hearts and stars. Search, categories, previews, clipboard, native sharing, symbols and kaomoji.
- [x] Grapheme-aware transformation. Supported single ASCII scalars use Unicode mappings. Other characters, including Vietnamese diacritics, combining sequences and emoji, pass through intact.
- [x] UIKit custom keyboard with alphabet, number, punctuation and special-symbol layouts, Shift, caps lock, space, return, repeat delete, keyboard switching, style selection and direct text insertion.
- [x] Six bundled keyboard themes, categories, interactive UIKit preview, selection and editing. Custom themes support colors, Photos images, key appearance, typeface, radius and borders. Local persistence supports editing, copying and deletion.
- [x] Shared keyboard preferences, offline fallback and manual installation guide. Full Access is disabled. The extension has no keystroke logging or networking path.

### Phase 2

- [x] Five tabs for Home, Fonts, Keyboard, Widgets and Themes. Home links to Wallpapers, App Icons and the selected theme.
- [x] Widget catalog with size and category filters, saved designs, editing and deletion. Nine templates cover digital and analog clocks, calendar, date, photo, custom text, quote, countdown and battery.
- [x] Widget editor with live native preview, template, size, typeface, text color, solid or gradient background, imported photo, alignment and template-specific content. Photo and text designs require input before saving.
- [x] WidgetKit bundle, App Intent design picker, shared storage, family-specific layout, timeline provider, native rendering, reload requests and Home Screen and Lock Screen setup guide.
- [x] Home Screen small, medium and large. Lock Screen circular, rectangular and inline where applicable. Calendar and photo use Home Screen sizes. Analog clock also supports circular and rectangular. The other templates support all six families.
- [x] Eight original wallpapers with category filters, detail views, Home Screen and Lock Screen previews, custom crop ratio, zoom, positioning, saving and sharing.
- [x] Eight original icon packs with eight glyphs per pack. Pack browsing, individual preview, multi-selection, export and manual Shortcuts instructions.
- [x] Eight coordinated themes across Minimal, Dark, Pastel, Cute, Retro, Nature, Gradient and Monochrome. Each combines a wallpaper, icon pack, widget designs, keyboard, Unicode style and color palette.
- [x] Theme previews, selection, customization, saved themes and deletion. Users can change components, edit or add widgets and apply a palette to widget colors.
- [x] Five-step setup progress. Keyboard and font steps reflect saved app preferences. Wallpaper, shortcut and widget installation steps depend on explicit user confirmation. The guide distinguishes saving a widget design from placing it in iOS.

## Architecture and integration

The shared FontBat scheme uses Swift 6, iOS 17.0 and the iOS 27.2 SDK. The project has three native targets and no third-party runtime dependencies.

| Target | Identifier | Role |
| --- | --- | --- |
| FontBat | com.linhpq.FontBat | SwiftUI app, catalogs, editors, export, local files and shared snapshot publishing |
| FontBatKeyboard | com.linhpq.FontBat.Keyboard | UIInputViewController, shared Unicode conversion and UIKit keyboard panel |
| FontBatWidgets | com.linhpq.FontBat.Widgets | WidgetKit bundle, App Intent configuration, timeline and shared SwiftUI artwork |

The composition root injects main-actor observable models, the navigation coordinator, actor-backed repositories and the artwork store. The app and keyboard share keyboard models, styles and the panel. The app and widget extension share the widget model and renderer. The editor previews native views directly.

All three targets resolve the same Resources/FontBat.entitlements file with group.com.linhpq.FontBat. Local keyboard settings remain in themes.json. Personalization data lives in personalization.json under Application Support. Both use atomic writes. The shared group holds keyboard.json, a lightweight widget index, one file per saved widget and a battery snapshot. The extension reads the selected design and falls back to a compatible saved design or the built-in digital clock when data is unavailable. The app reports failed synchronization and retains local saves.

A 24 MB cost-limited cache holds decoded artwork thumbnails. Catalogs use lazy lists and grids. The artwork actor downsamples selected photos, caches previews and processes full-resolution crops on export. Widget photos are capped at 900 pixels on their longest side. Keyboard photos are capped at 1024 pixels. The keyboard prepares its background image asynchronously.

## Files

Phase 1 started from an empty directory. Its [original report](PHASE1.md) lists the initial files and build results. The following inventory covers the current project and Phase 2 changes.

### Added in Phase 2

- Core/DesignSystem/ColorPicker.swift and Core/WidgetRendering/WidgetArtwork.swift
- Data/DataSources/ArtworkStore.swift, Data/DataSources/LibraryFile.swift and Data/Repositories/LocalPersonalRepository.swift
- Domain/Models/Theme.swift, Domain/Models/WidgetDesign.swift and Domain/RepositoryProtocols/PersonalRepository.swift
- Features/Widgets/PersonalModel.swift, WidgetView.swift and WidgetEditor.swift
- Features/Wallpapers/ArtworkModel.swift and WallpaperView.swift
- Features/Icons/IconView.swift
- Features/Themes/ThemesView.swift, ThemeDetail.swift and CustomizeTheme.swift
- WidgetExtension/WidgetBundle/FontBatWidgets.swift, Configuration/DesignIntent.swift, Entries/DesignEntry.swift, Providers/DesignProvider.swift and Views/DesignWidgetView.swift
- Resources/Widgets.plist and Resources/Artwork with 72 images
- COMPLETION.md

### Extended or regenerated in Phase 2

- App/AppCoordinator.swift and App/FontBatApp.swift
- Core/Shared/SharedStorage.swift and KeyboardPanel.swift
- Data/LocalThemeRepository.swift and Domain/KeyboardTheme.swift
- Features/Home/HomeView.swift, Features/Fonts/FontsModel.swift, Features/Fonts/FontsView.swift and Features/Keyboard/ThemeEditor.swift
- project.yml, FontBat.xcodeproj/project.pbxproj and the shared FontBat.xcscheme

The Phase 1 keyboard controller, Unicode engine, keyboard repository protocol, keyboard catalog, preview, app icon, keyboard plist and App Group entitlement remain part of the project.

## Artwork and licensing

The app icon, wallpapers and shortcut icons are original project artwork. The Phase 2 artwork was generated locally using Core Graphics paths, gradients and geometric shapes. No third-party image packs, fonts, stock images or remote assets were incorporated. No external artwork license or attribution is required. User-selected Photos content remains user-provided material.

The eight 1800 × 3600 JPEG wallpapers are Sand, Orbit, Cloud, Peach, Fever, Pine, Prism and Slate. Each pack includes 1024 × 1024 PNG artwork for Phone, Messages, Camera, Music, Mail, Clock, Photos and Notes. The original files are packaged as an Artwork folder to preserve portable PNGs. Both builds contain byte-identical copies of all 72 files. Original wallpaper export uses the source file. Cropping uses original pixels and lossless PNG output. Photos access is requested only when saving, with add-only permission. Image selection uses the system picker.

## Build commands and verification

Xcode 27.2 (27B52), Swift 6.0, Debug. The project was regenerated with xcodegen generate.

```sh
xcodebuild -project FontBat.xcodeproj -scheme FontBat -destination 'generic/platform=iOS Simulator' -derivedDataPath /private/tmp/FontBatSim -configuration Debug CODE_SIGNING_ALLOWED=NO CLANG_MODULE_CACHE_PATH=/private/tmp/FontBatModules SWIFT_MODULE_CACHE_PATH=/private/tmp/FontBatModules ONLY_ACTIVE_ARCH=NO build

xcodebuild -project FontBat.xcodeproj -scheme FontBat -destination 'generic/platform=iOS' -derivedDataPath /private/tmp/FontBatDevice -configuration Debug CODE_SIGNING_ALLOWED=NO CLANG_MODULE_CACHE_PATH=/private/tmp/FontBatModules SWIFT_MODULE_CACHE_PATH=/private/tmp/FontBatModules ONLY_ACTIVE_ARCH=NO build
```

| Build | Result | Products |
| --- | --- | --- |
| iOS Simulator Debug | BUILD SUCCEEDED | App and both extensions, arm64 and x86_64 |
| Generic iOS device Debug | BUILD SUCCEEDED | App and both extensions, arm64 |

Project inspection confirmed all three target identifiers, Swift version, deployment target, App Group entitlement paths and extension-only API restrictions. Both embedded plists have their expected extension point identifiers. The keyboard declares its principal class and RequestsOpenAccess false. Both bundles include Assets.car, the Photos add-only usage description, the widget App Intent metadata and all artwork. The build sandbox lacked access to the simulator service. Generic SDK compilation succeeded independently of that service.

## Partial capabilities and platform limits

- **Battery** uses real UIDevice data sampled by the app on activation and when saving a battery design. A timestamp accompanies the reading. The extension cannot guarantee a live battery feed. Unavailable readings show a message. [Apple battery API](https://developer.apple.com/documentation/uikit/uidevice/batterylevel)
- **Clocks** use system time formatting on iOS 18 and later for digital displays. Analog clocks and iOS 17 digital clocks use five-minute timeline entries scheduled six hours ahead. WidgetKit determines display timing, so the clocks can lag. Countdown uses dynamic date text and a deadline entry. Calendar and date request a refresh at the next local midnight. [WidgetKit scheduling](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date) · [Dynamic date rendering](https://developer.apple.com/documentation/widgetkit/displaying-dynamic-dates)
- **System customization** requires manual placement of widgets, wallpaper setup and Shortcuts creation. The app exports images and provides instructions. Shortcuts open apps while original app icons remain available. Font styles change Unicode characters. Lock Screen and tinted widgets follow system rendering choices. [Apple wallpaper setup](https://support.apple.com/en-us/102638) · [Apple Shortcuts guide](https://support.apple.com/guide/shortcuts/add-a-shortcut-to-the-home-screen-apd735880972/ios)
- **Keyboard** availability depends on the host app and field type. iOS may substitute its keyboard in secure and phone-number fields. Read-only group access is used when available. [Apple keyboard access guidance](https://developer.apple.com/documentation/uikit/configuring-open-access-for-a-custom-keyboard)

## Remaining blockers and device validation

A development team, provisioning for all three identifiers and the shared App Group are required for signed installation. The builds verify project-level entitlements only. The development account and physical-device access remain outside this build verification.

Before release, validate installation, keyboard switching and input in host apps, offline typing, grapheme rendering, shared theme synchronization, saved-design selection across multiple widgets, timeline delivery, battery readings, photo import and export, permission denial, Shortcuts setup, wallpaper cropping, persistence across launches and layout on iPhone and iPad. Check Lock Screen, dark and tinted rendering and extension memory use on hardware.

The project is ready for signed device validation. Runtime behavior and distribution readiness remain unverified.
