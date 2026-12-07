import QuotaMenuCore
import SwiftUI

@MainActor
struct QuotaSettingsDetail: View {
  let report: SettingsReport
  @Bindable var settings: QuotaDisplaySettings
  let percentAllowed: Bool
  let onRefresh: () -> Void

  var body: some View {
    Form {
      switch report.pane {
      case .menuBar:
        Section("Appearance") {
          Toggle(isOn: Binding(get: { percentAllowed && settings.options.showPercent }, set: { settings.options.showPercent = $0 })) {
            SettingsRowLabel("Show percentage in menu bar", subtitle: percentAllowed ? nil : "Disabled by QUOTA_AXI_MENU_PINS= for this launch.")
          }.disabled(!percentAllowed)
        }
      case .menu:
        Section("Usage") {
          Toggle("Show reported credit balances", isOn: $settings.options.showCredits)
        }
      case .provider:
        if let group = report.provider { providerSections(group) }
      }
    }
    .formStyle(.grouped)
    .scrollContentBackground(.hidden)
  }

  @ViewBuilder
  private func providerSections(_ group: QuotaProviderGroup) -> some View {
    Section {
      ProviderDetailHeaderRow(name: group.name, image: report.marks.image(for: group.id), refreshing: report.snapshot.refreshing,
        isEnabled: Binding(get: { !settings.options.hiddenProviders.contains(group.id) }, set: { settings.setProviderVisible($0, id: group.id) }),
        subtitle: report.snapshot.status, onRefresh: onRefresh)
    }
    let lanes = UsageMenuCardView.Model.lanes(for: group, snapshot: previewSnapshot)
    ForEach(Array(lanes.enumerated()), id: \.offset) { _, lane in
      Section {
        if let issue = lane.issue { Text(issue).font(.footnote).foregroundStyle(.secondary) }
        ForEach(Array(lane.entries.enumerated()), id: \.offset) { _, entry in
          switch entry {
          case .remaining(let metric):
            ProviderMetricInlineRow(metric: metric, title: metric.title, progressColor: lane.stale ? UsageMenuCardView.Model.staleProgressColor : lane.progressColor)
          case .text(let title, let detail, let reset):
            ProviderMetricInlineTextRow(title: title, value: [detail, reset].compactMap { $0 }.joined(separator: "\n"))
          }
        }
        ForEach(Array(lane.notes.enumerated()), id: \.offset) { _, note in Text(note).font(.footnote).foregroundStyle(.secondary) }
      } header: {
        Text(lane.account.isEmpty ? "Usage" : "Usage · \(lane.account)")
      }
    }
    let items = settings.items(for: group)
    if !items.isEmpty { ProviderUsageItemVisibilitySettingsView(provider: group.id, settings: settings, items: items) }
    if group.lanes.count == 1 {
      ProviderMenuBarPercentWindowPicker(windows: QuotaDisplaySettings.windows(in: group).filter { $0.shareOf == nil }, selection: Binding(get: { settings.options.badgeWindows[group.id] }, set: { settings.options.badgeWindows[group.id] = $0 }))
    }
  }

  private var previewSnapshot: QuotaMenuSnapshot {
    var snapshot = report.snapshot
    snapshot.display = settings.options
    return snapshot
  }
}
