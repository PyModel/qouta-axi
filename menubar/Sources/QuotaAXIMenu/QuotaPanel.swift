import AppKit
import QuotaMenuCore
import SwiftUI

struct QuotaMenuSnapshot {
  var groups: [QuotaProviderGroup]
  var status: String
  var message: String?
  var timestamp: Date
  var refreshing: Bool
  var display = QuotaDisplayOptions()
}

struct QuotaCardContent: View {
  let lanes: [UsageMenuCardView.Model]
  let overview: Bool
  let width: CGFloat

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      ForEach(Array(lanes.enumerated()), id: \.offset) { index, lane in
        if index > 0 { Divider().padding(.horizontal, UsageMenuCardLayout.horizontalPadding) }
        if overview {
          OverviewMenuCardRowView(model: lane, storageText: nil, width: width)
        } else {
          UsageMenuCardView(model: lane, width: width)
        }
      }
    }
    .frame(width: width, alignment: .leading)
  }
}

@MainActor
struct QuotaPanel {
  static let width: CGFloat = 310
  let snapshot: QuotaMenuSnapshot
  var documentWidth: CGFloat = Self.width
  let onSelect: (String?) -> Void

  func document(selection: String?) -> PanelColumn {
    let column = PanelColumn(width: documentWidth)
    if snapshot.groups.isEmpty {
      let model = UsageMenuCardView.Model(
        providerName: "Quota overview", subtitle: snapshot.status,
        notes: [snapshot.message].compactMap { $0 })
      appendDetail([model], to: column)
    } else if let group = snapshot.groups.first(where: { $0.id == selection }) {
      appendDetail(UsageMenuCardView.Model.lanes(for: group, snapshot: snapshot), to: column)
    } else {
      for (index, group) in snapshot.groups.enumerated() {
        if index > 0 { column.divider() }
        let content = QuotaCardContent(
          lanes: UsageMenuCardView.Model.lanes(for: group, snapshot: snapshot), overview: true,
          width: documentWidth)
        let row = MenuRowContainerView(
          payload: .init(
            content: AnyView(content), showsSubmenuIndicator: false,
            submenuIndicatorAlignment: .topTrailing, submenuIndicatorTopPadding: 0,
            allowsMenuHighlight: true,
            containsInteractiveControls: false, usesGPUSelection: false,
            onClick: { onSelect(group.id) }))
        row.setAccessibilityElement(true)
        row.setAccessibilityLabel(group.name)
        row.setAccessibilityValue(group.summary(at: snapshot.timestamp))
        row.setAccessibilityHelp("Show provider details")
        let height = ceil(row.measuredHeight(width: documentWidth))
        row.applyMeasuredSize(width: documentWidth, height: height)
        column.append(row, height: height)
      }
    }
    return column
  }

  private func appendDetail(_ lanes: [UsageMenuCardView.Model], to column: PanelColumn) {
    let host = MenuHostingView(
      rootView: QuotaCardContent(lanes: lanes, overview: false, width: documentWidth))
    let height = ceil(host.measuredFittingHeight(width: documentWidth))
    host.applyMeasuredHeight(width: documentWidth, height: height)
    column.append(host, height: height)
  }
}
