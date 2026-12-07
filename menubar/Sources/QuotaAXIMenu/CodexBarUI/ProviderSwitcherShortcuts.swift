import Foundation

/// Menu-local shortcuts, expressed independently of AppKit and global hotkey registration.
public enum ProviderSwitcherShortcuts {
    public static let actions = ["previous", "next"] + (1...9).map { "select\($0)" }
    public static let defaults = Dictionary(uniqueKeysWithValues:
        zip(Self.actions, ["left", "right"] + (1...9).map { "cmd+\($0)" }))

    public static func action(key: String, modifiers: [String], mapping: [String: String]) -> String? {
        let combination = (modifiers + [key.lowercased()]).joined(separator: "+")
        return self.actions.first { mapping[$0] == combination }
    }
}
