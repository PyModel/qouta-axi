import QuotaMenuCore
import SwiftUI

struct ProviderBarColorRow: View {
  let provider: QuotaProviderGroup
  @Bindable var settings: QuotaDisplaySettings

  var body: some View {
    HStack(spacing: 12) {
      VStack(alignment: .leading, spacing: 4) {
        Text("Bar color").font(.system(size: 13, weight: .medium))
        Text("Applies to \(provider.name)’s usage bars. Stale readings stay muted.")
          .font(.system(size: 11)).foregroundStyle(.secondary)
      }
      Spacer()
      AnchoredBarColorPicker(
        label: "Choose \(provider.name)’s bar color",
        selection: Binding(
          get: { settings.options.barColor(for: provider.id) },
          set: { settings.options.setBarColor($0, for: provider.id) })
      ).frame(width: 44, height: 24)
      Button("Use Default") { settings.options.barColors.removeValue(forKey: provider.id) }
        .disabled(settings.options.barColors[provider.id] == nil)
    }.padding(.horizontal, 18).padding(.vertical, 12).frame(minHeight: 68).modifier(
      SettingsSurface())
  }
}
