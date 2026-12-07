import AppKit
import Foundation

enum QuotaMenuState: String, CaseIterable {
    case normal, warning, exhausted, paused, offline, refreshing, unknown, disconnected

    var assetName: String {
        "QuotaMenu" + rawValue.prefix(1).uppercased() + String(rawValue.dropFirst())
    }

    var describesCapacity: Bool {
        self == .normal || self == .warning || self == .exhausted
    }

    var localizedStatus: String {
        switch self {
        case .normal: return String(localized: "Usage is up to date")
        case .warning: return String(localized: "Remaining capacity is low")
        case .exhausted: return String(localized: "No capacity remaining")
        case .paused: return String(localized: "Monitoring is paused")
        case .offline: return String(localized: "Offline; current usage is unavailable")
        case .refreshing: return String(localized: "Refreshing usage")
        case .unknown: return String(localized: "Current usage is unavailable")
        case .disconnected: return String(localized: "No account connected")
        }
    }
}

struct QuotaMenuPresentation {
    let requestedState: QuotaMenuState
    let remainingPercent: Int?
    let isFresh: Bool

    var state: QuotaMenuState {
        guard requestedState.describesCapacity else { return requestedState }
        guard isFresh, let remainingPercent,
              (0...100).contains(remainingPercent) else { return .unknown }
        if remainingPercent == 0 { return .exhausted }
        if requestedState == .exhausted { return .unknown }
        return requestedState
    }

    var percentageText: String? {
        guard state.describesCapacity, isFresh, let remainingPercent,
              (0...100).contains(remainingPercent) else { return nil }
        let formatter = NumberFormatter()
        formatter.numberStyle = .percent
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: Double(remainingPercent) / 100))
    }

    var accessibilityDescription: String {
        let status = state.localizedStatus
        if let percentage = percentageText {
            return String(localized: "Quota: \(status), \(percentage) remaining",
                          comment: "Menu bar accessibility label; percentage means remaining capacity")
        }
        return String(localized: "Quota: \(status)", comment: "Menu bar accessibility label")
    }
}

enum QuotaMenuAssetError: LocalizedError {
    case unavailable(String)

    var errorDescription: String? {
        switch self {
        case .unavailable(let name):
            return "Unable to load or copy the Quota image asset: \(name)."
        }
    }
}

@MainActor
enum QuotaMenuAssets {
    static func image(for state: QuotaMenuState, bundle: Bundle = .main) throws -> NSImage {
        let name = NSImage.Name(state.assetName)
        guard let source = bundle.image(forResource: name),
              let image = source.copy() as? NSImage else {
            throw QuotaMenuAssetError.unavailable(state.assetName)
        }
        image.isTemplate = true
        image.size = NSSize(width: 18, height: 18)
        return image
    }

    static func apply(
        _ presentation: QuotaMenuPresentation,
        to button: NSStatusBarButton,
        showsPercentage: Bool = false,
        bundle: Bundle = .main
    ) throws {
        do {
            button.image = try image(for: presentation.state, bundle: bundle)
        } catch {
            button.image = nil
            button.title = String(localized: "Quota")
            let unavailable = String(localized: "Quota: status icon unavailable")
            button.toolTip = unavailable
            button.setAccessibilityLabel(unavailable)
            throw error
        }
        button.title = showsPercentage ? (presentation.percentageText ?? "") : ""
        button.imagePosition = button.title.isEmpty ? .imageOnly : .imageLeading
        button.toolTip = presentation.accessibilityDescription
        button.setAccessibilityLabel(presentation.accessibilityDescription)
    }
}
