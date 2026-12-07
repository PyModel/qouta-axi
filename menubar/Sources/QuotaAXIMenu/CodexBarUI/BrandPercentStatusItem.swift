import AppKit

// CodexBar's untinted brand + percent path. Source revision and adapter boundaries in CodexBarUI.md.
@MainActor
enum BrandPercentStatusItem {
    static func apply(image: NSImage, title: String?, for button: NSStatusBarButton) {
        let value = Self.buttonTitle(title, hasImage: true)
        if button.image !== image {
            button.image = image
        }
        if button.title != value {
            button.title = value
        }
        let position: NSControl.ImagePosition = value.isEmpty ? .imageOnly : .imageLeft
        if button.imagePosition != position {
            button.imagePosition = position
        }
    }

    nonisolated static func buttonTitle(_ title: String?, hasImage: Bool, isDebugApp: Bool = false) -> String {
        var parts: [String] = []
        if let title, !title.isEmpty {
            parts.append(title)
        }
        if isDebugApp {
            parts.append("D")
        }
        let value = parts.joined(separator: " ")
        return hasImage && !value.isEmpty ? " \(value)" : value
    }
}
