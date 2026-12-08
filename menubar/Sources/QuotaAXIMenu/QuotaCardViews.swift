import SwiftUI

// The header and sections bind CodexBar's views to one CLI account lane rather than its UsageStore.
struct UsageMenuCardView: View {
  let model: Model
  let width: CGFloat

  var body: some View {
    UsageMenuCardHeaderAndUsageSectionView(
      model: model, layoutModel: model,
      bottomPadding: UsageMenuCardLayout.sectionBottomPadding, width: width)
  }
}

struct UsageMenuCardUsageSectionView: View {
  let model: UsageMenuCardView.Model
  let layoutModel: UsageMenuCardView.Model
  let showBottomDivider: Bool
  let bottomPadding: CGFloat
  let width: CGFloat
  var showsSectionDividers = true
  var compactMetrics = false
  @Environment(\.menuItemHighlighted) private var highlighted

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      if let issue = model.issue { UsageNotesContent(notes: [issue]) }
      ForEach(Array(model.entries.enumerated()), id: \.offset) { _, entry in
        switch entry {
        case .remaining(let metric):
          MetricRow(
            metric: metric, layoutMetric: metric, title: metric.title,
            progressColor: model.progressColor, isRetainedMeasurement: model.stale,
            compact: compactMetrics, showsBar: model.showUsageBars)
        case .text(let title, let detail, let reset):
          VStack(alignment: .leading, spacing: 6) {
            MetricRowHeader(
              title: title, layoutTitle: title, resetText: compactMetrics ? nil : reset,
              layoutResetText: compactMetrics ? nil : reset, isHighlighted: highlighted)
            UsageNotesContent(notes: [detail])
          }
        }
      }
      if !model.notes.isEmpty { UsageNotesContent(notes: model.notes) }
      if showBottomDivider { Divider() }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal, UsageMenuCardLayout.horizontalPadding)
    .padding(.top, UsageMenuCardLayout.usageSectionTopPadding)
    .padding(.bottom, bottomPadding)
    .frame(width: width, alignment: .leading)
  }
}

// The unmodified presentation sources use these two display enums and a localized string lookup.
enum MergedOverviewLayout { case detailed, compact }
enum WorkdayTickAppearance { case hidden, subtle, highContrast }
// swift-format-ignore: AlwaysUseLowerCamelCase
func L(_ key: String) -> String {
  switch key {
  case "Hidden by the global optional credits, spending & billing setting.":
    "Hidden because Show reported credit balances is off."
  case "usage_percent_suffix_left": "left"
  case "usage_percent_suffix_used": "used"
  case "quota_warnings_title": "Quota warnings"
  case "weekly_progress_work_days_title": "Work days"
  default: key
  }
}
