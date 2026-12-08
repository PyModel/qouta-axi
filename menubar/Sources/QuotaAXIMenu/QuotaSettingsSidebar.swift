import QuotaMenuCore
import SwiftUI

@MainActor
struct QuotaSettingsSidebar: View {
  @Bindable var report: SettingsReport
  let settings: QuotaDisplaySettings
  @FocusState.Binding var searchFocused: Bool
  @State private var search = ""
  @Environment(\.colorScheme) private var scheme

  private var panes: [SettingsPane] {
    let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
    let choices: [(SettingsPane, String)] = [
      (.menuBar, "Menu Bar appearance percentage preview"),
      (.menu, "Dropdown Menu usage bars reset times credits"),
    ]
    return (choices + report.snapshot.groups.map { (.provider($0.id), "\($0.name) provider") })
      .filter { query.isEmpty || $0.1.localizedCaseInsensitiveContains(query) }.map(\.0)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Text("Settings").font(.caption).foregroundStyle(.secondary).frame(
        maxWidth: .infinity, alignment: .trailing
      )
      .padding(.trailing, 18).frame(height: 59)
      HStack(spacing: 6) {
        Image(systemName: "magnifyingglass").accessibilityHidden(true)
        TextField("Search settings", text: $search).textFieldStyle(.plain).focused($searchFocused)
          .onSubmit { if let first = panes.first { report.pane = first } }
          .onExitCommand {
            search = ""
            searchFocused = false
          }
        Button {
          searchFocused = true
        } label: {
          Text("⌘F").font(.caption2)
        }
        .buttonStyle(.plain).keyboardShortcut("f").accessibilityLabel("Focus search")
      }.font(.system(size: 12)).padding(.horizontal, 8).frame(height: 31)
        .modifier(SettingsSurface(radius: 7)).padding(.horizontal, 14).padding(.top, 7).padding(
          .bottom, 14)
      List(selection: Binding($report.pane)) {
        if panes.contains(.menuBar) || panes.contains(.menu) {
          Section {
            if panes.contains(.menuBar) { preference(.menuBar, "menubar.rectangle", .blue) }
            if panes.contains(.menu) { preference(.menu, "filemenu.and.selection", .teal) }
          } header: {
            Text("Preferences").quotaScrollContent()
          }
        }
        let groups = report.snapshot.groups.filter { panes.contains(.provider($0.id)) }
        if !groups.isEmpty {
          Section {
            ForEach(groups, id: \.id) { group in
              let shown = !settings.options.hiddenProviders.contains(group.id)
              HStack(spacing: 10) {
                SettingsMark(group: group, marks: report.marks).frame(width: 23)
                Text(group.name).fontWeight(
                  report.pane == .provider(group.id) ? .semibold : .regular)
                Spacer(minLength: 4)
                Text(shown ? "On" : "Off").font(.system(size: 10, weight: .medium))
                  .foregroundStyle(shown ? SettingsInk.enabled(scheme) : Color.secondary)
              }.frame(minHeight: 28).tag(SettingsPane.provider(group.id))
                .contextMenu {
                  Button(shown ? "Hide in menu" : "Show in menu") {
                    settings.setProviderVisible(!shown, id: group.id)
                  }
                }
                .accessibilityElement(children: .combine)
            }
          } header: {
            HStack {
              Text("Providers")
              Spacer()
              Text("\(settings.options.groups(for: report.snapshot.groups).count) on").font(
                .caption2
              )
              .padding(.horizontal, 5).padding(.vertical, 1).background(
                .quaternary, in: RoundedRectangle(cornerRadius: 5))
            }.quotaScrollContent()
          }
        } else if panes.isEmpty || (search.isEmpty && report.snapshot.activity != .loading) {
          Text(search.isEmpty ? "No reported providers" : "No matching settings").font(.caption)
            .foregroundStyle(.secondary)
        }
      }.listStyle(.sidebar).scrollContentBackground(.hidden).environment(
        \.defaultMinListRowHeight, 34)
      Label("Local display settings", systemImage: "macwindow").font(.system(size: 10))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 18).padding(.vertical, 14)
    }
  }

  private func preference(_ pane: SettingsPane, _ symbol: String, _ color: Color) -> some View {
    HStack(spacing: 10) {
      Image(systemName: symbol).font(.system(size: 14)).foregroundStyle(.white).frame(
        width: 23, height: 23
      )
      .background(color.gradient, in: RoundedRectangle(cornerRadius: 6)).accessibilityHidden(true)
      Text(pane.title).fontWeight(report.pane == pane ? .semibold : .regular)
    }.frame(minHeight: 28).tag(pane)
  }
}
