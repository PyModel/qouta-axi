# Quota macOS integration

These are asset integration examples for Swift 5.9 and macOS 13 or later. They are not a complete application. No Swift compiler, Xcode, or macOS runtime was available in the creation environment, so the snippets and asset catalog have not been compiled or exercised in a running Mac app.

## Add the asset catalog

1. In Xcode, drag `Xcode/QuotaAssets.xcassets` from this package into your application's project. Enable **Copy items if needed** and select the macOS app target.
2. If the project already has an asset named `AppIcon`, choose one authoritative icon set. Replace that set deliberately, or rename the supplied set before importing it; do not leave duplicate asset names.
3. Select the app target, open **General → App Icons and Launch Screen**, and set **App Icon** to the imported app icon set name. The matching build setting is `ASSETCATALOG_COMPILER_APPICON_NAME`.
4. Select each `QuotaMenu…` image set. It should use its vector PDF, **Preserve Vector Data**, and **Render As → Template Image**. The menu artwork is 18 × 18 points. The separate 18 px and 36 px PNGs are alternative exports; they are not required when using the supplied PDF image sets.
5. Add the Swift example files to the app target only if you want to use these helpers. Keep resource names unchanged or update the mapping in `QuotaMenuState.assetName`.

The template setting applies to the monochrome menu bar and interface graphics. **Do not mark the full-color app icon as a template.** The operating system supplies the menu bar tint and selection appearance; the same template serves light and dark menu bars.

Apple references: [template images](https://developer.apple.com/documentation/appkit/nsimage/istemplate), [the menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar), [asset catalogs](https://developer.apple.com/documentation/xcode/configuring-your-app-icon), and [vector image set properties](https://developer.apple.com/library/archive/documentation/Xcode/Reference/xcode_ref-Asset_Catalog_Format/ImageSetType.html).

## Select the presentation state

| Asset | Meaning in the examples |
|---|---|
| `QuotaMenuNormal` | A fresh, valid capacity reading |
| `QuotaMenuWarning` | Fresh remaining capacity below your app's chosen warning threshold |
| `QuotaMenuExhausted` | Fresh reading with zero capacity remaining |
| `QuotaMenuPaused` | Monitoring deliberately paused |
| `QuotaMenuOffline` | Current usage unavailable because the app is offline |
| `QuotaMenuRefreshing` | A refresh is underway |
| `QuotaMenuUnknown` | No trustworthy current usage reading |
| `QuotaMenuDisconnected` | No account or service connected |

Every percentage in these examples means **capacity remaining**, never capacity used. Choose warning thresholds in your existing app logic; the asset package imposes no threshold. `QuotaMenuPresentation` suppresses percentages for stale and non-capacity states. Stale, missing, or out-of-range capacity readings map to `unknown`. Zero maps to `exhausted`; a conflicting exhausted state with positive remaining capacity maps to `unknown`. No missing reading becomes a healthy icon.

The state glyphs reinforce meaning with shape. Keep the descriptive text available to VoiceOver and in the menu itself. The static refreshing glyph does not require animation. If animation is added by your app, respect Reduce Motion. See [Apple accessibility guidance](https://developer.apple.com/design/human-interface-guidelines/accessibility).

## AppKit helper

`QuotaMenuAssets.swift` loads an image from the selected bundle, copies it before changing its attributes, and applies the presentation to an existing `NSStatusBarButton` on the main actor. It uses no force unwraps. If an asset cannot be loaded, it clears any old icon, displays the app name, sets an unavailable description, and throws an error for your app to report.

Call from your existing main-actor status item controller:

```swift
let presentation = QuotaMenuPresentation(
    requestedState: .normal,
    remainingPercent: 72,
    isFresh: true
)

if let button = statusItem.button {
    try QuotaMenuAssets.apply(presentation, to: button, showsPercentage: true)
}
```

This fragment assumes `statusItem` is an `NSStatusItem` retained by your controller, and that the surrounding function handles or propagates errors. Use `NSStatusItem.variableLength` when displaying a percentage beside the glyph. Connect your existing menu or action handler to the status item. Do not add a second AppKit item when using the SwiftUI scene below.

Apple references: [NSStatusItem](https://developer.apple.com/documentation/appkit/nsstatusitem), [bundle image loading](https://developer.apple.com/documentation/foundation/bundle/image(forresource:)), and [AppKit accessibility integration](https://developer.apple.com/documentation/accessibility/integrating-accessibility-into-your-app).

## SwiftUI menu bar scene

`QuotaMenuScene.swift` defines a reusable scene with real callback requirements for opening the overview, refreshing data, opening settings, and quitting. Supply those callbacks from your application's controller. It does not fetch usage, invent account data, open placeholder URLs, or define an `@main` app.

Add the scene in your existing `App.body`. The following fragment assumes your app already owns `showMenuBarItem`, `presentation`, and the four controller methods:

```swift
QuotaMenuScene(
    isInserted: $showMenuBarItem,
    presentation: presentation,
    actions: QuotaMenuActions(
        openOverview: controller.openOverview,
        refresh: controller.refreshUsage,
        openSettings: controller.openSettings,
        quit: controller.quit
    ),
    showsPercentage: true
)
```

The insertion binding lets the app honor the user's menu bar preference. The label uses template rendering, localized state descriptions, and an accessible description. The SwiftUI named-image initializer expects the catalog to be in the app's main resource bundle; adapt bundle lookup if moving these examples into a Swift package.

Use a native menu for the supplied actions. If your product later needs an interactive dashboard, make that a separate product decision. Apple documents [`MenuBarExtra`](https://developer.apple.com/documentation/swiftui/menubarextra) and its [insertion binding](https://developer.apple.com/documentation/swiftui/menubarextra/init(isinserted:content:label:)).

## Named colors

Use `Color("QuotaAccent")`, `Color("QuotaTextPrimary")`, `Color("QuotaTextSecondary")`, `Color("QuotaSurface")`, `Color("QuotaBackground")`, `Color("QuotaBorder")`, `Color("QuotaSuccess")`, `Color("QuotaWarning")`, and `Color("QuotaDanger")` for custom surfaces. Prefer the system's own menu colors and controls inside the menu bar menu. Keep text and status shapes visible in both appearances and with Increase Contrast enabled.

## Optional ICNS rebuild on a Mac

The traditional icon set contains 16, 32, 128, 256, and 512 point PNG representations at 1× and 2×. A 1024 pixel image is the 512 point 2× representation. On a Mac, run this command from the package's root folder to rebuild the supplied standalone icon:

```bash
iconutil -c icns "AppIcon/Quota.iconset" -o "AppIcon/Quota.icns"
```

For an Xcode asset catalog workflow, let Xcode compile the imported app icon. Do not configure a second competing icon source just because a standalone ICNS is also provided. See Apple's archived [high-resolution icon guidance](https://developer.apple.com/library/archive/documentation/GraphicsAnimation/Conceptual/HighResolutionOSX/Optimizing/Optimizing.html). This rebuild command was not run in the creation environment.

## Verify in the app

Build with your deployment target and inspect the icon at actual size in light, dark, selected, and high-contrast menu bars. Verify the 1× and 2× representations and VoiceOver labels. Exercise zero, missing, stale, disconnected, and refreshing readings. Confirm your real controller callbacks and keyboard shortcuts behave correctly. The pack's visual previews are not evidence of runtime integration.
