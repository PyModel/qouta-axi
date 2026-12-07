import SwiftUI

@MainActor
struct QuotaMenuActions {
    let openOverview: () -> Void
    let refresh: () -> Void
    let openSettings: () -> Void
    let quit: () -> Void
}

@available(macOS 13.0, *)
@MainActor
struct QuotaMenuLabel: View {
    let presentation: QuotaMenuPresentation
    var showsPercentage = false

    var body: some View {
        HStack(spacing: 4) {
            Image(presentation.state.assetName)
                .renderingMode(.template)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 18, height: 18)
            if showsPercentage, let percentage = presentation.percentageText {
                Text(verbatim: percentage)
                    .monospacedDigit()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: presentation.accessibilityDescription))
        .help(Text(verbatim: presentation.accessibilityDescription))
    }
}

@available(macOS 13.0, *)
@MainActor
struct QuotaMenuScene: Scene {
    @Binding var isInserted: Bool
    let presentation: QuotaMenuPresentation
    let actions: QuotaMenuActions
    var showsPercentage = false

    var body: some Scene {
        MenuBarExtra(isInserted: $isInserted) {
            Text(verbatim: presentation.accessibilityDescription)
            Divider()
            Button("Open Quota", action: actions.openOverview)
            Button("Refresh Usage", action: actions.refresh)
                .disabled(presentation.state == .refreshing || presentation.state == .disconnected)
            Button("Settings…", action: actions.openSettings)
                .keyboardShortcut(",")
            Divider()
            Button("Quit Quota", action: actions.quit)
                .keyboardShortcut("q")
        } label: {
            QuotaMenuLabel(presentation: presentation, showsPercentage: showsPercentage)
        }
        .menuBarExtraStyle(.menu)
    }
}
