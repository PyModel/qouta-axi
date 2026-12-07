import AppKit
import SwiftUI

/// Adapted from PreferencesView: window-scoped state; Quota AXI owns the pane contents.
@MainActor
struct QuotaPreferencesView: View {
    @Bindable var selection: SettingsReport
    let settings: QuotaDisplaySettings
    let percentAllowed: Bool
    let onRefresh: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @State private var sidebarWidth: Double = SettingsPane.sidebarWidth
    /// Measured titlebar height used to size the detail titlebar cover. Read from the window rather
    /// than from a `GeometryReader`: SwiftUI hands the top safe-area inset to the detail scroll view as
    /// a content inset, so a proxy read inside this column returns zero and collapses the cover.
    @State private var detailTitlebarInset: CGFloat = 0
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    /// The persisted width, guarded against out-of-range values (edited defaults,
    /// bounds that shrank in an update) so a bad stored value can't wreck the layout.
    private var clampedSidebarWidth: CGFloat {
        min(max(self.sidebarWidth, SettingsPane.sidebarMinWidth), SettingsPane.sidebarMaxWidth)
    }

    var body: some View {
        Group {
            if #available(macOS 26.0, *) {
                self.splitViewLayout
            } else {
                self.legacyLayout
            }
        }
        .frame(
            minWidth: SettingsPane.windowMinWidth,
            idealWidth: SettingsPane.windowWidth,
            maxWidth: .infinity,
            minHeight: SettingsPane.windowMinHeight,
            idealHeight: SettingsPane.windowHeight,
            maxHeight: .infinity)
        .background {
            SettingsWindowAppearanceBridge(colorScheme: self.colorScheme, windowTitle: self.selection.title)
                .allowsHitTesting(false)
        }
    }

    /// macOS 26+: a standard split view, so the sidebar, toolbar, search field and scroll edge
    /// effects all come from the system and adopt Liquid Glass natively.
    @available(macOS 26.0, *)
    private var splitViewLayout: some View {
        NavigationSplitView(columnVisibility: self.$columnVisibility) {
            self.sidebar
                .modifier(SettingsSidebarSizing(width: self.$sidebarWidth))
        } detail: {
            self.detailView
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .navigationTitle(self.selection.title)
                .toolbar {
                    ToolbarItem(placement: .navigation) {
                        SettingsHistoryButtons(selection: self.selection)
                    }
                }
        }
    }

    /// macOS 14/15: hand-built sidebar and titlebar backing.
    private var legacyLayout: some View {
        HStack(spacing: 0) {
            // Golden Gate-style sidebar: edge-to-edge material with a hairline separator,
            // no floating card chrome. The material ignores the safe area so it runs up
            // behind the transparent titlebar. The width is user-resizable via the
            // input-only drag strip overlaid on the detail pane's leading edge.
            self.sidebar
                .frame(width: self.clampedSidebarWidth)
                .background {
                    SettingsSidebarMaterial()
                        .ignoresSafeArea()
                }

            Divider()
                .ignoresSafeArea()

            self.detailView
                .frame(
                    maxWidth: SettingsPane.detailMaxWidth,
                    maxHeight: .infinity,
                    alignment: .topLeading)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                // The panes hide their scroll background, and the window uses a transparent full-size
                // titlebar, so without an opaque detail backing the grouped Form content renders through
                // the titlebar region and overlaps the window title. Mirror the sidebar's material so the
                // detail-side titlebar region has a stable backing in every pane and appearance. The
                // zero-sized reader reports the window's titlebar height so the cover below matches it.
                .background {
                    SettingsDetailMaterial()
                        .ignoresSafeArea()
                        .overlay {
                            SettingsTitlebarInsetReader(inset: self.$detailTitlebarInset)
                                .frame(width: 0, height: 0)
                        }
                }
                // Cover the transparent titlebar strip over the detail so scrolling Form content stays
                // below it — matching the sidebar's clean top edge instead of riding up over the window
                // title. The window draws its title above this cover.
                .overlay(alignment: .top) {
                    SettingsDetailTitlebarCoverMaterial()
                        .frame(height: self.detailTitlebarInset)
                        .frame(maxWidth: .infinity)
                        .ignoresSafeArea(edges: .top)
                        .allowsHitTesting(false)
                }
                .safeAreaInset(edge: .top, spacing: 0) {
                    SettingsHistoryButtons(selection: self.selection)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                }
                .overlay(alignment: .leading) {
                    self.sidebarResizeHandle
                }
        }
    }

    @ViewBuilder
    private var sidebarResizeHandle: some View {
        let handle = SidebarResizeHandle(
            width: self.$sidebarWidth,
            minWidth: SettingsPane.sidebarMinWidth,
            maxWidth: SettingsPane.sidebarMaxWidth)
            .frame(width: SidebarResizeHandleView.grabWidth)
            .ignoresSafeArea()
        if #available(macOS 15.0, *) {
            handle.pointerStyle(.columnResize)
        } else {
            handle
        }
    }

    private var sidebar: some View {
        QuotaSettingsSidebar(report: self.selection, settings: self.settings)
    }

    private var detailView: some View {
        QuotaSettingsDetail(report: self.selection, settings: self.settings, percentAllowed: self.percentAllowed, onRefresh: self.onRefresh)
            .id(self.selection.pane)
    }
}

@MainActor
struct SettingsHistoryButtons: View {
    @Bindable var selection: SettingsReport

    var body: some View {
        ControlGroup {
            Button {
                self.selection.goBack()
            } label: {
                Label(L("Back"), systemImage: "chevron.backward")
            }
            .disabled(!self.selection.canGoBack)
            .keyboardShortcut("[", modifiers: .command)
            .help(L("Back"))

            Button {
                self.selection.goForward()
            } label: {
                Label(L("Forward"), systemImage: "chevron.forward")
            }
            .disabled(!self.selection.canGoForward)
            .keyboardShortcut("]", modifiers: .command)
            .help(L("Forward"))
        }
        .controlGroupStyle(.navigation)
        .labelStyle(.iconOnly)
        .fixedSize()
    }
}

@MainActor
private struct SettingsSidebarMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        self.configure(view)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        self.configure(nsView)
    }

    private func configure(_ view: NSVisualEffectView) {
        view.material = .sidebar
        view.blendingMode = .behindWindow
        view.state = .followsWindowActiveState
    }
}

/// Opaque window-background backing for the detail column. Because the detail panes hide their
/// grouped-Form scroll background and the window uses a transparent full-size titlebar, the detail
/// needs its own backing so scrolling content cannot render through the titlebar region.
@MainActor
private struct SettingsDetailMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        self.configure(view)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        self.configure(nsView)
    }

    private func configure(_ view: NSVisualEffectView) {
        view.material = .windowBackground
        view.blendingMode = .behindWindow
        view.state = .followsWindowActiveState
    }
}

/// Reports the window's titlebar height - the strip the transparent full-size titlebar draws over - so the
/// detail cover can match it exactly.
@MainActor
private struct SettingsTitlebarInsetReader: NSViewRepresentable {
    @Binding var inset: CGFloat

    @MainActor
    final class InsetReadingView: NSView {
        var onChange: ((CGFloat) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            self.report()
        }

        override func layout() {
            super.layout()
            self.report()
        }

        private func report() {
            guard let window else { return }
            self.onChange?(max(0, window.frame.height - window.contentLayoutRect.height))
        }
    }

    func makeNSView(context: Context) -> InsetReadingView {
        let view = InsetReadingView()
        self.configure(view)
        return view
    }

    func updateNSView(_ nsView: InsetReadingView, context: Context) {
        self.configure(nsView)
    }

    private func configure(_ view: InsetReadingView) {
        view.onChange = { value in
            // Reported from AppKit's layout pass; defer so SwiftUI state does not change mid-update.
            DispatchQueue.main.async {
                guard self.inset != value else { return }
                self.inset = value
            }
        }
    }
}

/// The titlebar strip over the detail column. Blends *within* the window so scrolled Form content frosts
/// as it passes underneath, the way a standard macOS toolbar treats content scrolling under it, instead of
/// being cut off against a flat fill.
@MainActor
private struct SettingsDetailTitlebarCoverMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        self.configure(view)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        self.configure(nsView)
    }

    private func configure(_ view: NSVisualEffectView) {
        view.material = .headerView
        view.blendingMode = .withinWindow
        view.state = .followsWindowActiveState
    }
}
