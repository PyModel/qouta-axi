import AppKit
import QuotaMenuCore
import SwiftUI

enum QuotaReadActivity {
  case idle, loading, refreshing
}

struct QuotaMenuSnapshot {
  var groups: [QuotaProviderGroup]
  var status: String
  var message: String?
  var timestamp: Date
  var activity: QuotaReadActivity = .idle
  var display = QuotaDisplayOptions()
  var badgeProviderID: String?
}

struct QuotaLoadingLabel: View {
  static let title = "Loading quota…"
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    HStack(spacing: 8) {
      if reduceMotion {
        Image(systemName: "hourglass")
      } else {
        ProgressView().progressViewStyle(.circular).controlSize(.small)
      }
      Text(Self.title)
    }
    .font(.callout).foregroundStyle(.secondary)
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .ignore).accessibilityLabel(Self.title)
  }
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
    if snapshot.activity == .loading {
      column.append(MenuHostingView(rootView: QuotaLoadingLabel()), height: 44, inset: 16)
    } else if snapshot.groups.isEmpty {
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
        let row = MenuRowContainerView(content: AnyView(content), onClick: { onSelect(group.id) })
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
