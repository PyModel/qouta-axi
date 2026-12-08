import SwiftUI

extension QuotaDisplayOptions {
  func barColor(for provider: String) -> Color {
    guard let rgb = barColors[provider] else {
      return Color(nsColor: QuotaPalette.tint(for: provider))
    }
    return QuotaPalette.rgb(rgb)
  }

  mutating func setBarColor(_ color: Color, for provider: String) {
    guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return }
    func byte(_ component: CGFloat) -> Int { Int((min(1, max(0, component)) * 255).rounded()) }
    barColors[provider] =
      byte(rgb.redComponent) << 16 | byte(rgb.greenComponent) << 8 | byte(rgb.blueComponent)
  }
}

enum QuotaPalette {
  // Default descriptor accents from the reference, keyed by quota-axi IDs.
  static func tint(for id: String) -> NSColor {
    let rgb: Int? =
      switch id {
      case "claude": 0xCC7C5E
      case "codex": 0x49A3B0
      case "agy": 0x60BA7E
      case "cursor": 0xF54E00
      case "copilot": 0xA855F7
      case "minimax", "kimi": 0xFE603C
      case "alibaba": 0xFF6A00
      case "mimo": 0xFF6900
      case "openrouter": 0x6467F2
      case "opencode-go": 0x3B82F6
      case "grok": 0x10A37F
      case "zai": 0xE85A6A
      case "deepseek": 0x4D6BFE
      case "commandcode": 0x8C4EDD
      case "devin": 0x317CFF
      case "muse": 0x0668E1
      case "elevenlabs": 0xEBEBE6
      default: nil
      }
    guard let rgb else { return .controlAccentColor }
    return NSColor(
      srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
      blue: CGFloat(rgb & 255) / 255, alpha: 1)
  }

  static func rgb(_ value: Int) -> Color {
    Color(
      .sRGB, red: Double(value >> 16) / 255, green: Double(value >> 8 & 255) / 255,
      blue: Double(value & 255) / 255, opacity: 1)
  }
}
