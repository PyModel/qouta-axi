import AppKit
import SwiftUI

/// AppKit owns the window and traffic lights.
@MainActor
struct QuotaPreferencesView: View {
  @Bindable var selection: SettingsReport
  let settings: QuotaDisplaySettings
  let percentAllowed: Bool
  let onRefresh: () -> Void
  @Environment(\.colorScheme) private var scheme
  @State private var sidebarWidth: Double = SettingsPane.sidebarWidth
  @State private var sidebarVisible = true
  @State private var showsHelp = false
  @FocusState private var searchFocused: Bool

  var body: some View {
    HStack(spacing: 0) {
      if sidebarVisible {
        QuotaSettingsSidebar(report: selection, settings: settings, searchFocused: $searchFocused)
          .frame(width: sidebarWidth)
          .background(.regularMaterial)
        Divider()
      }
      VStack(spacing: 0) {
        HStack(spacing: 14) {
          Button {
            sidebarVisible.toggle()
          } label: {
            Image(systemName: "sidebar.left")
          }
          .keyboardShortcut("s", modifiers: [.command, .shift])
          .help("Toggle sidebar (⇧⌘S)").accessibilityLabel("Toggle sidebar")
          if !sidebarVisible {
            Button {
              sidebarVisible = true
              Task { @MainActor in
                await Task.yield()
                searchFocused = true
              }
            } label: {
              Image(systemName: "magnifyingglass")
            }
            .keyboardShortcut("f").accessibilityLabel("Search settings")
          }
          Text(selection.title).font(.system(size: 14, weight: .semibold))
          Spacer()
          if selection.canGoBack || selection.canGoForward {
            Button {
              selection.goBack()
            } label: {
              Image(systemName: "chevron.backward")
            }
            .disabled(!selection.canGoBack).keyboardShortcut("[").accessibilityLabel("Back")
            Button {
              selection.goForward()
            } label: {
              Image(systemName: "chevron.forward")
            }
            .disabled(!selection.canGoForward).keyboardShortcut("]").accessibilityLabel("Forward")
          }
          Button {
            showsHelp = true
          } label: {
            Image(systemName: "questionmark.circle")
          }
          .accessibilityLabel("About display settings").help("About display settings")
        }.buttonStyle(.plain).font(.system(size: 15))
          .padding(.leading, sidebarVisible ? 22 : 88).padding(.trailing, 22).frame(height: 59)
        Divider()
        QuotaSettingsDetail(
          report: selection, settings: settings, percentAllowed: percentAllowed,
          onRefresh: onRefresh
        )
        .id(selection.pane)
      }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(SettingsInk.page(scheme))
        .overlay(alignment: .leading) {
          if sidebarVisible {
            SidebarResizeHandle(
              width: $sidebarWidth, minWidth: SettingsPane.sidebarMinWidth,
              maxWidth: SettingsPane.sidebarMaxWidth
            )
            .frame(width: SidebarResizeHandleView.grabWidth).accessibilityHidden(true)
          }
        }
    }.ignoresSafeArea(.container, edges: .top)
      .frame(minWidth: SettingsPane.windowMinWidth, minHeight: SettingsPane.windowMinHeight)
      .background {
        SettingsWindowAppearanceBridge(colorScheme: scheme, windowTitle: selection.title)
          .allowsHitTesting(false)
      }
      .alert("About display settings", isPresented: $showsHelp) {
        Button("Done") {}
      } message: {
        Text(
          "Changes apply immediately on this Mac. Showing a provider does not sign in or change CLI reads. Use ⌘F to search settings and ⇧⌘S to toggle the sidebar."
        )
      }
  }
}
