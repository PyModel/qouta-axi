import QuotaMenuCore
import SwiftUI

/// CodexBar's percent-window picker, bound to CLI window IDs instead of a CodexBar layout.
@MainActor
struct ProviderMenuBarPercentWindowPicker: View {
    let windows: [QuotaWindow]
    @Binding var selection: String?

    var body: some View {
        Section {
            self.picker
        } footer: {
            SettingsSectionFooter("The badge and provider tile use this reading. Card visibility is separate. A missing or expired window shows a dash.")
        }
    }

    private var picker: some View {
        Picker("Menu bar quota window", selection: self.$selection) {
            Text("Automatic")
                .tag(String?.none)
            if let selection, !self.windows.contains(where: { $0.id == selection }) {
                Text("\(selection) (unavailable)")
                    .tag(String?.some(selection))
            }
            ForEach(self.windows, id: \.id) { window in
                Text(window.label)
                    .tag(String?.some(window.id))
            }
        }
        .pickerStyle(.menu)
        .listRowSeparator(.hidden)
    }
}
