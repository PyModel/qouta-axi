import QuotaMenuCore
import SwiftUI

@MainActor
struct QuotaSettingsDetail: View {
  let report: SettingsReport
  @Bindable var settings: QuotaDisplaySettings
  let percentAllowed: Bool
  let onRefresh: () -> Void
  @State private var managing = false

  private var enabled: [QuotaProviderGroup] { settings.options.groups(for: report.snapshot.groups) }

  var body: some View {
    GeometryReader { geometry in
      ScrollView {
        VStack(alignment: .leading, spacing: 26) {
          switch report.pane {
          case .menuBar: appearance
          case .menu: dropdown(wide: geometry.size.width >= 708)
          case .provider:
            if let group = report.provider {
              SettingsProviderDetail(
                group: group, report: report, settings: settings, onRefresh: onRefresh)
            }
          }
          Label("Display changes apply immediately on this Mac.", systemImage: "checkmark.circle")
            .font(.system(size: 10)).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
          .padding(.horizontal, geometry.size.width >= 708 ? 40 : 22).padding(.vertical, 32)
          .frame(maxWidth: SettingsPane.detailMaxWidth).frame(maxWidth: .infinity)
          .quotaScrollContent()
      }
    }.sheet(isPresented: $managing) {
      VStack(alignment: .leading, spacing: 14) {
        Text("Manage providers").font(.title3.weight(.semibold))
        Text("Choose which providers appear in the menu. This does not change CLI reads.").font(
          .callout
        ).foregroundStyle(.secondary)
        Divider()
        ScrollView {
          VStack(spacing: 0) {
            ForEach(report.snapshot.groups, id: \.id) { group in
              Toggle(isOn: settings.visibility(for: group.id)) {
                HStack {
                  SettingsMark(group: group, marks: report.marks)
                  Text(group.name)
                  Spacer()
                }
              }.toggleStyle(.switch).controlSize(.small).padding(.vertical, 7)
            }
          }.padding(.horizontal, 2).quotaScrollContent()
        }
        Divider()
        HStack {
          Spacer()
          Button("Done") { managing = false }.keyboardShortcut(.defaultAction)
        }
      }.padding(22).frame(width: 390, height: 400)
    }
  }

  @ViewBuilder private var appearance: some View {
    SettingsHeading(title: "Appearance", subtitle: "Choose how usage appears in your menu bar.")
    SettingsSwitchRow(
      title: "Show percentage in menu bar",
      detail: percentAllowed
        ? "Show the quota reading next to the selected provider’s icon."
        : "Disabled by QUOTA_AXI_MENU_PINS= for this launch.",
      isOn: Binding(
        get: { percentAllowed && settings.options.showPercent },
        set: { settings.options.showPercent = $0 })
    )
    .disabled(!percentAllowed).modifier(SettingsSurface())
    if report.snapshot.activity == .loading {
      QuotaLoadingLabel()
    } else {
      providerAppearance
    }
  }

  @ViewBuilder private var providerAppearance: some View {
    SettingsBlock(title: "Menu bar preview", caption: "Illustration · current settings") {
      SettingsDesktopPreview(
        group: enabled.first { $0.id == report.snapshot.badgeProviderID } ?? enabled.first,
        report: report, showsValue: percentAllowed && settings.options.showPercent)
      hint("The preview updates as you change your settings.")
    }
    VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 8) {
        Text("Enabled providers").font(.system(size: 12, weight: .semibold))
        Text("\(enabled.count) of \(report.snapshot.groups.count)").font(.caption).foregroundStyle(
          .secondary)
        Spacer()
        Button("Manage…") { managing = true }.buttonStyle(.link).font(.caption).disabled(
          report.snapshot.groups.isEmpty)
      }
      if enabled.isEmpty {
        hint(report.snapshot.message ?? "Enable a provider to see it here.")
      } else {
        SettingsChips {
          ForEach(enabled, id: \.id) { group in
            Button {
              report.pane = .provider(group.id)
            } label: {
              HStack(spacing: 6) {
                SettingsMark(group: group, marks: report.marks, size: 15)
                Text(group.name)
              }
              .font(.system(size: 11)).padding(.horizontal, 10).frame(minHeight: 35)
              .modifier(SettingsSurface(radius: 7)).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel("\(group.name) settings")
          }
        }
        hint("Select a provider to adjust its settings.")
      }
    }
  }

  @ViewBuilder private func dropdown(wide: Bool) -> some View {
    SettingsHeading(
      title: "Display", subtitle: "Keep the dropdown focused on the details you need.")
    let layout =
      wide
      ? AnyLayout(HStackLayout(alignment: .top, spacing: 24))
      : AnyLayout(VStackLayout(alignment: .leading, spacing: 24))
    layout {
      SettingsBlock(title: "Menu details") {
        VStack(spacing: 0) {
          SettingsSwitchRow(
            title: "Show usage bars", detail: "Compare remaining quota at a glance.",
            isOn: $settings.options.showUsageBars)
          Divider()
          SettingsSwitchRow(
            title: "Show reset times", detail: "Include reported window reset times.",
            isOn: $settings.options.showResetTimes)
          Divider()
          SettingsSwitchRow(
            title: "Show reported credit balances",
            detail: "Include balances when the CLI reports them.",
            isOn: $settings.options.showCredits)
        }.modifier(SettingsSurface())
      }
      SettingsBlock(title: "Dropdown preview", caption: "Latest report") {
        if report.snapshot.activity == .loading {
          QuotaLoadingLabel()
        } else {
          SettingsDropdownPreview(groups: enabled, report: report, options: settings.options)
        }
      }.frame(width: wide ? 274 : nil)
    }
  }

  private func hint(_ text: String) -> some View {
    Text(text).font(.system(size: 11)).foregroundStyle(.secondary)
  }
}

extension QuotaDisplaySettings {
  func visibility(for id: String) -> Binding<Bool> {
    Binding(
      get: { !self.options.hiddenProviders.contains(id) },
      set: { self.setProviderVisible($0, id: id) })
  }
}
