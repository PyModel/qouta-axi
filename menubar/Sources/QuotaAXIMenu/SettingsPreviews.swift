import QuotaMenuCore
import SwiftUI

@MainActor
struct SettingsDesktopPreview: View {
  let group: QuotaProviderGroup?
  let report: SettingsReport
  let showsValue: Bool
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceTransparency) private var opaque

  var body: some View {
    let dark = scheme == .dark
    VStack(spacing: 0) {
      HStack(spacing: 14) {
        Text("Finder").bold()
        Text("File")
        Text("View")
        Spacer(minLength: 4)
        if let group {
          HStack(spacing: 4) {
            SettingsMark(group: group, marks: report.marks, size: 14)
            if showsValue {
              Text(group.badgeText(at: report.snapshot.timestamp))
              .monospacedDigit()
            }
          }.help(group.summary(at: report.snapshot.timestamp))
        } else {
          Image(systemName: "gauge.with.needle")
          if showsValue { Text("—") }
        }
        Image(systemName: "wifi")
        Image(systemName: "battery.100percent")
        Text("9:41").monospacedDigit()
      }.font(.system(size: 10)).padding(.horizontal, 14).frame(height: 32)
        .background(SettingsInk.page(scheme).opacity(opaque ? 1 : 0.65))
      Label(
        group == nil
          ? "No visible provider" : (showsValue ? "Provider icon & quota" : "Provider icon only"),
        systemImage: "menubar.rectangle"
      )
      .font(.system(size: 11, weight: .medium)).padding(.horizontal, 12).padding(.vertical, 8)
      .background(
        SettingsInk.page(scheme).opacity(opaque ? 1 : 0.55), in: RoundedRectangle(cornerRadius: 8)
      )
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }.frame(height: 172)
      .background {
        GeometryReader { bounds in
          ZStack {
            LinearGradient(
              colors: (dark ? [0x223e68, 0x3a5084, 0x5d527b] : [0xccdef5, 0xb0c5ec, 0xd3c7e7]).map(
                SettingsInk.rgb), startPoint: .topLeading, endPoint: .trailing)
            Ellipse().fill(.white.opacity(dark ? 0.07 : 0.30))
              .frame(width: bounds.size.width * 0.95, height: 270).rotationEffect(.degrees(-14))
              .offset(x: 45, y: 155)
          }.frame(width: bounds.size.width, height: bounds.size.height)
        }
      }.clipShape(RoundedRectangle(cornerRadius: 11))
      .overlay {
        RoundedRectangle(cornerRadius: 11).strokeBorder(.primary.opacity(0.12)).allowsHitTesting(
          false)
      }
      .accessibilityElement(children: .ignore).accessibilityLabel("Illustrative menu bar")
      .accessibilityValue(
        group.map {
          showsValue
            ? "\($0.name): \($0.summary(at: report.snapshot.timestamp))" : "\($0.name) icon only"
        } ?? "No visible provider")
  }
}

@MainActor
struct SettingsDropdownPreview: View {
  let groups: [QuotaProviderGroup]
  let report: SettingsReport
  let options: QuotaDisplayOptions

  var body: some View {
    var snapshot = report.snapshot
    snapshot.display = options
    return VStack(alignment: .leading, spacing: 0) {
      HStack {
        Text("Usage overview").fontWeight(.semibold)
        Spacer()
      }.padding(14)
      if groups.isEmpty {
        Text(snapshot.message ?? "No providers enabled.").foregroundStyle(.secondary).padding(14)
      }
      ForEach(groups, id: \.id) { group in
        ForEach(
          Array(UsageMenuCardView.Model.lanes(for: group, snapshot: snapshot).enumerated()),
          id: \.offset
        ) { _, lane in
          Divider()
          VStack(alignment: .leading, spacing: 7) {
            HStack {
              SettingsMark(group: group, marks: report.marks, size: 16)
              Text(group.name).fontWeight(.semibold)
              Text(lane.account)
            }
            if let issue = lane.issue { Text(issue).foregroundStyle(.secondary) }
            ForEach(Array(lane.entries.enumerated()), id: \.offset) { _, entry in
              switch entry {
              case .remaining(let metric):
                HStack {
                  Text(metric.title)
                  Spacer()
                  Text(metric.percentLabel).monospacedDigit()
                }
                if lane.showUsageBars {
                  ProgressView(value: metric.percent, total: 100).tint(
                    lane.visibleProgressColor
                  ).accessibilityHidden(true)
                }
                if let reset = metric.resetText {
                  Text(reset).font(.caption2).foregroundStyle(.secondary)
                }
              case .text(let title, let detail, let reset):
                Text("\(title): \(detail)")
                if let reset { Text(reset).font(.caption2).foregroundStyle(.secondary) }
              }
            }
            ForEach(Array(lane.notes.enumerated()), id: \.offset) { _, note in
              Text(note).foregroundStyle(.secondary)
            }
          }.padding(14)
        }
      }
      Divider()
      HStack {
        Text("Settings…")
        Spacer()
        Text("⌘,")
      }.foregroundStyle(.secondary).padding(12)
    }.font(.system(size: 11)).modifier(SettingsSurface(radius: 12))
  }
}
