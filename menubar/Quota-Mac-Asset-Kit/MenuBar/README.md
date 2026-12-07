# Menu bar template symbols

Eight original 18 × 18 pt vectors share one Q-shaped silhouette. `svg/` contains editable masters; `pdf/` contains 18 pt vector exports; `png/` contains 18 px (1×) and 36 px (2×) images. `Xcode/QuotaAssets.xcassets` contains the same names as vector-PDF template image sets.

Use these as template images. Their pixels are black with transparency; macOS supplies the appearance. Do not tint the menu bar glyph mint or substitute the colorful app icon. Dark/light previews are examples, not separate shipping image files.

`normal` indicates current data; `warning` means low remaining capacity; `exhausted` means zero; `paused` means the user paused refresh; `offline` means refresh cannot reach its source; `refreshing` is a static refresh symbol; `unknown` means no trustworthy current value; `disconnected` means no account is connected. Do not map a failed refresh or absent value to normal or 100% remaining. Thresholds are product decisions, not embedded in these assets.

The 18 pt canvas is this design's choice, not an Apple-mandated dimension. Supply accessible labels and meaningful values in app code. Shape and text distinguish states without relying on color. The refresh glyph is intentionally static; any future animation must respect Reduce Motion.
