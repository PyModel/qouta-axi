import SwiftUI

/// Native pop-up settings selector shared by settings rows.
/// Older Xcode builds keep the SDK 26 workaround for disabled `Picker` rows on macOS 27 (#1904).
struct SettingsMenuPicker<Value: Hashable, Label: View, OptionLabel: View>: View {
    @Binding private var selection: Value
    private let options: [Value]
    private let label: () -> Label
    private let optionLabel: (Value) -> OptionLabel

    init(
        selection: Binding<Value>,
        options: [Value],
        @ViewBuilder label: @escaping () -> Label,
        @ViewBuilder optionLabel: @escaping (Value) -> OptionLabel)
    {
        self._selection = selection
        self.options = options
        self.label = label
        self.optionLabel = optionLabel
    }

    private var displayedOptions: [Value] {
        SettingsMenuPickerOptions.displayed(self.options, selection: self.selection)
    }

    var body: some View {
        // Official Xcode 27 builds pair Swift 6.4 with SDK 27; older Xcode builds retain the workaround.
        #if compiler(>=6.4)
        Picker(selection: self.$selection) {
            ForEach(self.displayedOptions, id: \.self) { option in
                self.optionLabel(option)
                    .tag(option)
            }
        } label: {
            self.label()
        }
        .pickerStyle(.menu)
        #else
        LabeledContent {
            Menu {
                ForEach(self.options, id: \.self) { option in
                    Button {
                        self.selection = option
                    } label: {
                        HStack {
                            if self.selection == option {
                                Image(systemName: "checkmark")
                            }
                            self.optionLabel(option)
                        }
                    }
                }
            } label: {
                self.optionLabel(self.selection)
                    .foregroundStyle(.primary)
            }
            .menuStyle(.button)
            .buttonStyle(.borderless)
            .fixedSize()
        } label: {
            self.label()
        }
        #endif
    }
}

enum SettingsMenuPickerOptions {
    /// Native `Picker` only shows a selection with a matching tag, so keep imported off-list values visible.
    static func displayed<Value: Hashable>(_ options: [Value], selection: Value) -> [Value] {
        options.contains(selection) ? options : options + [selection]
    }
}

/// Two-line label for grouped-form rows that genuinely need a supporting sentence.
struct SettingsRowLabel: View {
    @Environment(\.isEnabled) private var isEnabled
    let title: String
    let subtitle: String?

    init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(self.title)
                .foregroundStyle(self.isEnabled ? .primary : .secondary)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Section footer for grouped forms. macOS renders bare footer text trailing-aligned
/// at body size, which reads badly for long captions; this pins it leading at footnote
/// size in secondary color, matching System Settings captions.
struct SettingsSectionFooter<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        self.content
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension SettingsSectionFooter where Content == Text {
    init(_ text: String) {
        self.init { Text(text) }
    }
}
