# Quota — macOS Asset Kit

A complete designed asset system for a Mac menu bar utility: a Q-shaped capacity gauge, a graphite app tile, a luminous mint accent, and clear monochrome status symbols.

**Start here:** open `Preview/Quota-Asset-Overview.png` for the visual system or `Preview/Quota-Asset-Guide.html` for the interactive guide. Import `Xcode/QuotaAssets.xcassets` into the Mac app when you are ready to integrate the resources.

This is a standalone asset deliverable. No existing Quota project or established brand assets were available to inspect, so the identity is newly designed. The examples assume a usage/capacity utility and use illustrative account data. The primary display spelling is **Quota**; alternate **Qouta** wordmarks are included in `Brand/Alternate-Spelling`.

## What is included

| Folder | Contents |
|---|---|
| `AppIcon` | Original transparent generated icon artwork; 64–1024 px PNG exports; optical small-icon SVG; complete ten-slot Mac iconset; standalone ICNS |
| `MenuBar` | Eight 18 pt template glyphs; editable SVGs; vector PDFs; 18/36 px PNGs; state manifest |
| `Brand` | Q mark and original outlined wordmark in ink, white, and mint; SVG, PDF, and PNG exports; alternate spelling |
| `UI` | 36 original interface glyphs; SVG, PDF, 24/48 px PNG exports; Xcode name mapping; reference sheet |
| `Illustrations` | Four original concepts in light and dark appearances; editable 320×240 SVGs and 1×/2× PNG exports; reference sheet |
| `Tokens` | Brand palette, nine adaptive semantic colors, spacing, corner radii, typography, and motion tokens in JSON/CSS |
| `Xcode` | Asset catalog with the app icon, menu templates, interface icons, adaptive illustrations, brand assets, About badge, and colors |
| `Integration` | AppKit and SwiftUI resource examples, accessibility labels, state handling, and import instructions |
| `IconComposer` | Two 1024×1024 editable foreground layers, an unmasked composition, and import instructions |
| `Marketing` | 1200×630 social card, 2400×1200 banner, and a 660×420 installer background with 2× export |
| `Preview` | Visual overview SVG/PNG and a self-contained interactive HTML guide |
| `Source` | Portable source builders, export tooling, and the image-generation brief |

`asset-manifest.csv` lists individual delivered files. `checksums.sha256` records their hashes, excluding itself. `validation.json` records the checks actually run and the remaining platform-specific checks.

## App icon

The material icon is the primary Dock/Finder identity. Its original generated PNG is preserved. PNG exports are resizes of that artwork; they have not been retouched. The smallest native app-icon representations use a separately drawn optical vector to keep the Q readable at 16 and 32 points.

The traditional `.iconset` and `AppIcon.appiconset` both contain:

| Logical size | 1× pixels | 2× pixels |
|---|---:|---:|
| 16 pt | 16 | 32 |
| 32 pt | 32 | 64 |
| 128 pt | 128 | 256 |
| 256 pt | 256 | 512 |
| 512 pt | 512 | 1024 |

`AppIcon/Quota.icns` is a real ICNS container with PNG representations, not a renamed PNG. It was decoded and its representations checked in this environment. The macOS `iconutil` and Xcode build were not available; a rebuild command is in the integration guide.

The flat editable logo and Icon Composer layers are companion interpretations of the material icon, not exact traces. The Icon Composer folder contains **source artwork**, not a compiled `.icon` document. Use Apple's Icon Composer on a Mac to finish that format and preview its appearance variants.

## Menu bar states

| Asset | Intended meaning |
|---|---|
| `QuotaMenuNormal` | Fresh usage data is available |
| `QuotaMenuWarning` | Remaining capacity is low |
| `QuotaMenuExhausted` | Zero capacity remains |
| `QuotaMenuPaused` | The user paused updates |
| `QuotaMenuOffline` | The data source cannot be reached |
| `QuotaMenuRefreshing` | A refresh is underway |
| `QuotaMenuUnknown` | Current usage is unknown or stale |
| `QuotaMenuDisconnected` | No account is connected |

All eight share one Q silhouette. The interior symbol distinguishes each state without depending on color. They are **black artwork with transparency** and are configured as template images. macOS supplies their tint in light, dark, and selected appearances. The 18 pt canvas is a design choice, not an Apple-mandated dimension.

Use an optional text label for the remaining percentage; do not bake numbers into the glyph. In the examples, **72% means 72% remaining**. Product warning thresholds are not imposed by this asset pack. Unknown, stale, disconnected, or failed reads must not display a healthy state or 100% remaining. The refreshing image is deliberately static.

## Colors and interface use

The identity colors are graphite `#151B23`, mint `#34DDB1`, and ivory `#F3F5F1`. Mint works as an accent and on dark surfaces. For small accent text on white or ivory, the light semantic accent is the darker `#087A61`.

The native semantic color assets adapt to light/dark appearance. Prefer AppKit/SwiftUI system menu materials and controls in actual menu bar menus. Preserve the user's Increase Contrast and Reduce Motion behavior. The kit's raw illustrations are decorative artwork; pair them with real explanatory copy and working actions.

The custom interface icons are editable originals. For standard native commands, Apple's built-in symbols remain a valid integration choice. No provider trademarks or downloaded third-party icon packs are included.

## Quick Xcode setup

1. Drag `Xcode/QuotaAssets.xcassets` into the macOS target.
2. Set the app icon asset name to `AppIcon`, resolving any existing asset with that name deliberately.
3. Use `Image("QuotaMenuNormal").renderingMode(.template)` in SwiftUI or the provided AppKit helper. Keep the menu glyph at 18×18 points.
4. Use the semantic colors by name, such as `Color("QuotaAccent")`.
5. For About/onboarding views, use `QuotaAppBadge`, `QuotaBrandMark`, and `QuotaBrandWordmark`. The latter two adapt their ink/white appearance automatically.
6. Follow `Integration/README.md` to wire real application actions and accessible state labels.

The Swift files are integration examples, not a complete app. They were inspected but **not compiled** here because no Swift/Xcode/macOS runtime was available. The HTML guide passed source and dependency checks; an actual browser interaction test was unavailable. The rendered SVG/PNG overview and reference sheets were visually reviewed.

## Editable and reproducible sources

The vector files open in standard vector editors. Brand marks and wordmarks are outlined geometry with no font dependency. Marketing SVGs retain editable text using DejaVu Sans with a sans-serif fallback; PNG exports preserve the rendered text. No font binaries are bundled.

Builders need Python 3, Node.js with `sharp`, and Inkscape on PATH. From the kit root, use:

```bash
python3 Source/build-core.py
python3 Source/build-interface.py
node Source/export-assets.cjs
python3 Source/build-presentation.py
node Source/render-presentation.cjs
python3 Source/build-guide.py
```

These regenerate derivatives from the supplied sources. The original material icon is a retained generated master; rebuilding it requires a new image-generation request and will not reproduce its pixels exactly. The exact generation prompt is retained separately.

## Apple references

- [Template images / NSImage.isTemplate](https://developer.apple.com/documentation/appkit/nsimage/istemplate)
- [Menu bar design](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar)
- [App icon design](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- [Icon Composer](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer)
- [Traditional high-resolution icon exports](https://developer.apple.com/library/archive/documentation/GraphicsAnimation/Conceptual/HighResolutionOSX/Optimizing/Optimizing.html)
- [Image set format](https://developer.apple.com/library/archive/documentation/Xcode/Reference/xcode_ref-Asset_Catalog_Format/ImageSetType.html)

Created December 7, 2026.
