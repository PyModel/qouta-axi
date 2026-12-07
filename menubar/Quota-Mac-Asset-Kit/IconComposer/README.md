# Quota Icon Composer source artwork

This folder provides editable foreground artwork for Apple's Icon Composer. **The SVG layers are not a compiled `.icon` file.** Creating and inspecting the final Icon Composer file requires Icon Composer on macOS.

## Layers and suggested appearance

| Source | Canvas | Role |
|---|---|---|
| `01-Quota-Ring.svg` | 1024 × 1024 | Main Q ring |
| `02-Quota-Tail.svg` | 1024 × 1024 | Q tail / capacity marker |

Both layers share an unmasked canvas. Preserve their alignment when importing. Suggested starting colors are **#151B23** for the background and **#34DDB1** for the mint foreground. Define background treatment and material effects in Icon Composer so the system can render them appropriately.

## Build the `.icon` file on a Mac

1. Open Icon Composer from **Xcode → Open Developer Tool → Icon Composer**, or install it from [Apple's Icon Composer page](https://developer.apple.com/icon-composer/).
2. Create a document named `QuotaAppIcon`. Select the Mac platform, and use the 1024 × 1024 canvas.
3. Import the ring and tail SVGs. Keep the ring behind the tail. Group the two foreground shapes when you want them to receive one consistent material treatment.
4. Set the background to #151B23 and start the foreground at #34DDB1. Preview material effects at small and large icon sizes; the mark must remain legible without relying on a highlight.
5. Configure and inspect default, dark, and mono appearances. Check light/dark clear and tinted variants through the mono options. Let Icon Composer apply highlights, shadows, and the outer mask.
6. Save the actual `.icon` document. Drag that file into your Xcode app target and set **General → App Icons and Launch Screen → App Icon** to `QuotaAppIcon`.
7. Build and inspect the resulting icon on the macOS versions your app supports.

Apple recommends vector layer artwork, outlined shapes/text, meaningful layer names, and no exported canvas mask. Background colors/gradients and effects such as blur, shadow, specular highlights, opacity, and translucency should be configured in Icon Composer. See [Creating your app icon using Icon Composer](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer) and [App icons in the Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/app-icons).

## Choosing the integration path

You can use the supplied conventional `AppIcon.appiconset` immediately as an asset catalog source, or finish the layered Icon Composer workflow. Apple states that adding a matching Icon Composer file replaces the existing app icon asset catalog and causes Xcode to generate fallback images for older system releases. If you require the exact original asset-catalog rendering on older releases, keep the asset catalog path instead. Do not assume both icon sources will apply independently.

The package includes static design exports. No Icon Composer document was saved, no Xcode asset compilation was run, and no Liquid Glass runtime rendering was verified in the creation environment.
