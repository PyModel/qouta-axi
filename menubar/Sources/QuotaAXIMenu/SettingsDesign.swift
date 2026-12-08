import QuotaMenuCore
import SwiftUI

// Native counterparts of the Settings handoff's page, group, and setting-row styles.
enum SettingsInk {
  static func rgb(_ value: Int) -> Color { QuotaPalette.rgb(value) }
  static func page(_ scheme: ColorScheme) -> Color { rgb(scheme == .dark ? 0x242428 : 0xf6f6f8) }
  static func card(_ scheme: ColorScheme) -> Color { rgb(scheme == .dark ? 0x2e2e33 : 0xffffff) }
  static func enabled(_ scheme: ColorScheme) -> Color { rgb(scheme == .dark ? 0x8bd5a5 : 0x257246) }
}

struct SettingsSurface: ViewModifier {
  @Environment(\.colorScheme) private var scheme
  @Environment(\.colorSchemeContrast) private var contrast
  var radius: CGFloat = 10
  func body(content: Content) -> some View {
    let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
    content.background(SettingsInk.card(scheme), in: shape)
      .overlay {
        shape.strokeBorder(.primary.opacity(contrast == .increased ? 0.44 : 0.12), lineWidth: 1)
          .allowsHitTesting(false)
      }
  }
}

struct SettingsMark: View {
  let group: QuotaProviderGroup
  let marks: ProviderMarks
  var size: CGFloat = 19
  var body: some View {
    if let image = marks.image(for: group.id) {
      Image(nsImage: image).renderingMode(.template).resizable().scaledToFit()
        .frame(width: size, height: size).accessibilityHidden(true)
    }
  }
}

struct SettingsHeading: View {
  let title: String
  let subtitle: String
  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(title).font(.system(size: 20, weight: .semibold)).accessibilityAddTraits(.isHeader)
      Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
    }
  }
}

struct SettingsBlock<Content: View>: View {
  let title: String
  var caption: String? = nil
  @ViewBuilder var content: Content
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text(title).font(.system(size: 12, weight: .semibold)).accessibilityAddTraits(.isHeader)
        Spacer()
        if let caption { Text(caption).font(.caption).foregroundStyle(.secondary) }
      }
      content
    }
  }
}

struct SettingsSwitchRow: View {
  let title: String
  let detail: String
  @Binding var isOn: Bool
  var body: some View {
    Toggle(isOn: $isOn) {
      VStack(alignment: .leading, spacing: 4) {
        Text(title).font(.system(size: 13, weight: .medium))
        Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(
          horizontal: false, vertical: true)
      }.frame(maxWidth: .infinity, alignment: .leading)
    }.toggleStyle(.switch).controlSize(.small)
      .padding(.horizontal, 18).padding(.vertical, 12).frame(minHeight: 68)
  }
}

struct SettingsChips: Layout {
  private func positions(_ proposal: ProposedViewSize, _ subviews: Subviews) -> ([CGPoint], CGSize)
  {
    let available = proposal.width ?? .infinity
    var points: [CGPoint] = []
    var x: CGFloat = 0
    var y: CGFloat = 0
    var row: CGFloat = 0
    var widest: CGFloat = 0
    for view in subviews {
      let size = view.sizeThatFits(.unspecified)
      if x > 0 && x + size.width > available {
        x = 0
        y += row + 7
        row = 0
      }
      points.append(CGPoint(x: x, y: y))
      widest = max(widest, x + size.width)
      x += size.width + 7
      row = max(row, size.height)
    }
    return (points, CGSize(width: proposal.width ?? widest, height: y + row))
  }
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    positions(proposal, subviews).1
  }
  func placeSubviews(
    in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
  ) {
    for (view, p) in zip(subviews, positions(.init(width: bounds.width, height: nil), subviews).0) {
      view.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
    }
  }
}
