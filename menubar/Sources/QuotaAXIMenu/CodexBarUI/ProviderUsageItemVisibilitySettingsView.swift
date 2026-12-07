import SwiftUI

@MainActor
struct ProviderUsageItemVisibilitySettingsView: View {
    let provider: String
    @Bindable var settings: QuotaDisplaySettings
    let items: [ProviderUsageItemDescriptor]

    var body: some View {
        Section {
            ForEach(self.items) { item in
                Toggle(
                    isOn: Binding(
                        get: { self.settings.isUsageItemVisible(item.id, for: self.provider) },
                        set: { isVisible in
                            self.settings.setUsageItemVisible(
                                isVisible,
                                itemID: item.id,
                                for: self.provider)
                        })) {
                    VStack(alignment: .leading) {
                        Text(item.title)
                        if item.requiresOptionalUsage, !self.settings.showOptionalCreditsAndExtraUsage {
                            Text(L("Hidden by the global optional credits, spending & billing setting."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .toggleStyle(.checkbox)
            }

            Button(L("Restore Defaults")) {
                self.settings.restoreDefaultUsageItemVisibility(for: self.provider)
            }
            .disabled(!self.settings.hasCustomUsageItemVisibility(for: self.provider))
        } header: {
            Text(L("Visible usage items"))
        } footer: {
            SettingsSectionFooter(L(
                "Choose which usage rows appear in this provider's menu, Settings preview, and Overview."))
        }
    }
}
