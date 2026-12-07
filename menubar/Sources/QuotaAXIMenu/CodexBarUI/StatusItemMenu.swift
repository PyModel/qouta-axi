import AppKit

enum StatusItemMenuProviderNavigationDirection {
    case previous
    case next
}

final class StatusItemMenu: NSMenu {
    var handleTrackedKey: ((NSEvent) -> Bool)?

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if self.handleTrackedKey?(event) == true { return true }
        return super.performKeyEquivalent(with: event)
    }

    nonisolated static func isPersistentRefreshShortcut(for event: NSEvent) -> Bool {
        guard event.type == .keyDown else { return false }
        let relevantModifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        return relevantModifiers == .command && event.charactersIgnoringModifiers?.lowercased() == "r"
    }

    nonisolated static func providerShortcutAction(
        for event: NSEvent, mapping: [String: String] = ProviderSwitcherShortcuts.defaults) -> String?
    {
        guard event.type == .keyDown else { return nil }
        let characters = event.modifierFlags.contains(.shift)
            ? event.characters(byApplyingModifiers: []) : event.charactersIgnoringModifiers
        let key = switch event.keyCode {
        case 123: "left"
        case 124: "right"
        default: characters?.lowercased() ?? ""
        }
        let modifiers: [(NSEvent.ModifierFlags, String)] = [
            (.control, "ctrl"), (.option, "alt"), (.shift, "shift"), (.command, "cmd"),
        ]
        return ProviderSwitcherShortcuts.action(
            key: key, modifiers: modifiers.filter { event.modifierFlags.contains($0.0) }.map(\.1), mapping: mapping)
    }

    nonisolated static func providerNavigationDirection(
        for event: NSEvent, mapping: [String: String] = ProviderSwitcherShortcuts.defaults)
        -> StatusItemMenuProviderNavigationDirection?
    {
        switch self.providerShortcutAction(for: event, mapping: mapping) {
        case "previous": .previous
        case "next": .next
        default: nil
        }
    }

    nonisolated static func providerSelectionIndex(
        for event: NSEvent, mapping: [String: String] = ProviderSwitcherShortcuts.defaults) -> Int?
    {
        guard let action = self.providerShortcutAction(for: event, mapping: mapping),
              action.hasPrefix("select"), let index = Int(action.dropFirst(6)) else { return nil }
        return index - 1
    }
}
