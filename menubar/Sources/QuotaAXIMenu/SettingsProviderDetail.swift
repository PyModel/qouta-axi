import QuotaMenuCore
import SwiftUI

@MainActor
struct SettingsProviderDetail: View {
  let group: QuotaProviderGroup
  let report: SettingsReport
  @Bindable var settings: QuotaDisplaySettings
  let onRefresh: () -> Void
  @State private var details = false
  @Environment(\.colorScheme) private var scheme

  private var lanes: [UsageMenuCardView.Model] {
    var snapshot = report.snapshot
    snapshot.display = settings.options
    return UsageMenuCardView.Model.lanes(for: group, snapshot: snapshot)
  }

  var body: some View {
    let enabled = !settings.options.hiddenProviders.contains(group.id)
    HStack(spacing: 14) {
      SettingsMark(group: group, marks: report.marks, size: 26).frame(width: 43, height: 43)
        .modifier(SettingsSurface(radius: 11))
      SettingsHeading(title: group.name, subtitle: "Manage visibility and quota display.")
      Spacer()
      Text(enabled ? "Enabled" : "Not enabled").font(.system(size: 11, weight: .medium))
        .foregroundStyle(enabled ? SettingsInk.enabled(scheme) : Color.secondary)
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(
          (enabled ? Color.green : .secondary).opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
    }
    SettingsSwitchRow(
      title: "Enable \(group.name)",
      detail: "Include this provider in the menu without changing CLI reads.",
      isOn: settings.visibility(for: group.id)
    )
    .modifier(SettingsSurface())
    SettingsBlock(title: "Provider status") {
      HStack(spacing: 12) {
        VStack(alignment: .leading, spacing: 5) {
          ForEach(Array(group.lanes.enumerated()), id: \.offset) { index, provider in
            Text(
              (group.lanes.count > 1 ? "Account \(index + 1) · " : "")
                + (provider.state.issue ?? "Fresh report")
            )
            .font(.system(size: 13, weight: .medium))
          }
          Text(report.snapshot.status).font(.caption).foregroundStyle(.secondary)
        }
        Spacer()
        Button("Details…") { details = true }
        Button(action: onRefresh) { Image(systemName: "arrow.clockwise") }.accessibilityLabel(
          "Refresh quota"
        ).help("Refresh quota").disabled(report.snapshot.activity != .idle)
      }.padding(18).frame(minHeight: 68).modifier(SettingsSurface())
        .alert("\(group.name) report details", isPresented: $details) {
          Button("Done") {}
        } message: {
          Text(
            "Status comes from the local quota-axi CLI. Enabled means visible, not signed in. To inspect credential availability, run quota-axi auth in Terminal."
          )
        }
    }
    ProviderBarColorRow(provider: group, settings: settings)
    ForEach(Array(lanes.enumerated()), id: \.offset) { _, lane in
      SettingsBlock(
        title: lane.account.isEmpty ? "Usage appearance" : "Usage · \(lane.account)",
        caption: lane.stale ? "Stale report" : "CLI report"
      ) {
        VStack(alignment: .leading, spacing: 14) {
          if let issue = lane.issue { Text(issue).font(.caption).foregroundStyle(.secondary) }
          ForEach(Array(lane.entries.enumerated()), id: \.offset) { index, entry in
            if index > 0 { Divider() }
            switch entry {
            case .remaining(let metric):
              VStack(alignment: .leading, spacing: 7) {
                Text(metric.title).font(.callout)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                  Text(quotaPercent(metric.percent) ?? "—").font(
                    .system(size: index == 0 ? 34 : 21, weight: .medium)
                  ).monospacedDigit()
                  Text("remaining").font(.caption).foregroundStyle(.secondary)
                }
                if lane.showUsageBars {
                  ProgressView(value: metric.percent, total: 100).tint(
                    lane.visibleProgressColor
                  ).accessibilityHidden(true)
                }
                if let reset = metric.resetText {
                  Text(reset).font(.caption).foregroundStyle(.secondary)
                }
              }.accessibilityElement(children: .combine)
            case .text(let title, let detail, let reset):
              ProviderMetricInlineTextRow(
                title: title, value: [detail, reset].compactMap { $0 }.joined(separator: "\n"))
            }
          }
          ForEach(Array(lane.notes.enumerated()), id: \.offset) { _, note in
            Text(note).font(.callout)
          }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(22).modifier(SettingsSurface())
      }
    }
    let items = settings.items(for: group)
    if !items.isEmpty {
      VStack(alignment: .leading, spacing: 10) {
        ProviderUsageItemVisibilitySettingsView(
          provider: group.id, settings: settings, items: items)
      }.frame(maxWidth: .infinity, alignment: .leading).padding(18).modifier(SettingsSurface())
    }
    if group.lanes.count == 1 {
      VStack(alignment: .leading, spacing: 8) {
        ProviderMenuBarPercentWindowPicker(
          windows: QuotaDisplaySettings.windows(in: group).filter { $0.shareOf == nil },
          selection: Binding(
            get: { settings.options.badgeWindows[group.id] },
            set: { settings.options.badgeWindows[group.id] = $0 }))
      }.frame(maxWidth: .infinity, alignment: .leading).padding(18).modifier(SettingsSurface())
    }
  }
}
