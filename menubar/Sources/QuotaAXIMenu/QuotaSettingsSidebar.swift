import QuotaMenuCore
import SwiftUI

// PreferencesSidebar.swift, with CLI providers in report order and no sorting or service polling.
@MainActor
struct QuotaSettingsSidebar: View {
  @Bindable var report: SettingsReport
  let settings: QuotaDisplaySettings
  @State private var searchText = ""

  var body: some View {
    if #available(macOS 26.0, *) {
      content.searchable(text: $searchText, placement: .sidebar, prompt: L("Search settings"))
    } else {
      VStack(spacing: 0) {
        SettingsSidebarSearchField(searchText: $searchText)
          .padding(.horizontal, 8)
          .padding(.top, 16)
          .padding(.bottom, 8)
        content
      }.padding(.horizontal, 8)
    }
  }

  private func matches(_ title: String) -> Bool {
    let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    return query.isEmpty || title.localizedCaseInsensitiveContains(query)
  }

  private var content: some View {
    List(selection: Binding($report.pane)) {
      Section {
        if matches("Menu Bar") { SettingsSidebarPaneRow(pane: .menuBar, systemImage: "menubar.rectangle", color: .blue) }
        if matches("Menu") { SettingsSidebarPaneRow(pane: .menu, systemImage: "filemenu.and.selection", color: .teal) }
      }
      Section {
        let providers = report.snapshot.groups.filter { matches($0.name) }
        ForEach(providers, id: \.id) { group in
          providerRow(group).tag(SettingsPane.provider(group.id))
        }
        if providers.isEmpty {
          Text(searchText.isEmpty ? "No reported providers" : "No matching providers").font(.caption).foregroundStyle(.secondary)
        }
      } header: {
        HStack(spacing: 4) {
          Text("Providers")
          Spacer()
          Text("\(report.snapshot.groups.filter { !settings.options.hiddenProviders.contains($0.id) }.count) on")
            .foregroundStyle(.tertiary).monospacedDigit().padding(.trailing, 10)
        }
      }
    }
    .listStyle(.sidebar)
    .scrollContentBackground(.hidden)
  }

  private func providerRow(_ group: QuotaProviderGroup) -> some View {
    let shown = !settings.options.hiddenProviders.contains(group.id)
    return HStack(spacing: 8) {
      if let brand = report.marks.image(for: group.id) {
        Image(nsImage: brand).resizable().scaledToFit().frame(width: 16, height: 16)
          .foregroundStyle(shown ? .primary : .secondary).accessibilityHidden(true)
      }
      Text(group.name).foregroundStyle(shown ? .primary : .secondary)
      Spacer(minLength: 4)
    }
    .opacity(shown ? 1 : 0.62)
    .contextMenu {
      Button(shown ? "Hide in menu" : "Show in menu") { settings.setProviderVisible(!shown, id: group.id) }
    }
    .accessibilityLabel(shown ? group.name : "\(group.name) — hidden from menu")
  }
}
