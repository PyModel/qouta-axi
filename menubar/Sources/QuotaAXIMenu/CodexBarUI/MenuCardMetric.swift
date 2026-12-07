import Foundation
import QuotaMenuCore

extension UsageMenuCardView.Model {
    enum PercentStyle: String {
        case left
        case used

        var labelSuffix: String {
            switch self {
            case .left: L("usage_percent_suffix_left")
            case .used: L("usage_percent_suffix_used")
            }
        }

        var accessibilityLabel: String {
            switch self {
            case .left: L("Usage remaining")
            case .used: L("Usage used")
            }
        }
    }

    struct Metric: Identifiable {
        struct LinePresentation: Equatable {
            let titleText: String
            let resetText: String?
            let metaText: String?
        }

        let id: String
        var title: String
        var percent: Double
        let percentStyle: PercentStyle
        var statusText: String?
        var resetText: String?
        var detailText: String?
        var dailyTargetText: String?
        var detailLeftText: String?
        var detailRightText: String?
        var pacePercent: Double?
        /// True when detailLeftText/detailRightText came from a pace forecast.
        let detailIsPaceDerived: Bool
        let paceOnTop: Bool
        let warningMarkerPercents: [Double]
        let workdayMarkerPercents: [Double]
        let workdayTickAppearance: WorkdayTickAppearance
        let cardStyle: Bool
        let isSyntheticCreditLane: Bool
        let retainedMeasurementOverride: Bool?
        var helpText: String?

        init(
            id: String,
            title: String,
            percent: Double,
            percentStyle: PercentStyle,
            statusText: String? = nil,
            resetText: String?,
            detailText: String?,
            detailLeftText: String?,
            detailRightText: String?,
            pacePercent: Double?,
            detailIsPaceDerived: Bool = false,
            paceOnTop: Bool,
            warningMarkerPercents: [Double] = [],
            workdayMarkerPercents: [Double] = [],
            workdayTickAppearance: WorkdayTickAppearance = .subtle,
            cardStyle: Bool = false,
            isSyntheticCreditLane: Bool = false,
            retainedMeasurementOverride: Bool? = nil)
        {
            self.id = id
            self.title = title
            self.percent = percent
            self.percentStyle = percentStyle
            self.statusText = statusText
            self.resetText = resetText
            self.detailText = detailText
            self.detailLeftText = detailLeftText
            self.detailRightText = detailRightText
            self.pacePercent = pacePercent
            self.detailIsPaceDerived = detailIsPaceDerived
            self.paceOnTop = paceOnTop
            self.warningMarkerPercents = warningMarkerPercents
            self.workdayMarkerPercents = workdayMarkerPercents
            self.workdayTickAppearance = workdayTickAppearance
            self.cardStyle = cardStyle
            self.isSyntheticCreditLane = isSyntheticCreditLane
            self.retainedMeasurementOverride = retainedMeasurementOverride
        }

        var percentLabel: String {
            "\(quotaPercent(self.percent) ?? "—") \(self.percentStyle.labelSuffix)"
        }

        func linePresentation(title: String) -> LinePresentation {
            // Keep the title aligned with the configured used/remaining label semantics.
            let metaParts = [
                self.detailLeftText,
                self.detailRightText,
            ].compactMap { text -> String? in
                guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
                    return nil
                }
                return text
            }
            return LinePresentation(
                titleText: "\(title) \(self.percentLabel)",
                resetText: self.resetText,
                metaText: metaParts.isEmpty ? nil : metaParts.joined(separator: " · "))
        }
    }
}
