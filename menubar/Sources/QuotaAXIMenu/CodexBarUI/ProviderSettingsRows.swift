import SwiftUI

@MainActor
struct ProviderDetailHeaderRow: View {
    let name: String
    let image: NSImage?
    let refreshing: Bool
    @Binding var isEnabled: Bool
    let subtitle: String
    let onRefresh: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ProviderDetailBrandIcon(brand: self.image)

            VStack(alignment: .leading, spacing: 2) {
                Text(self.name)
                    .font(.title3.weight(.semibold))

                Text(self.detailSubtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            Button {
                self.onRefresh()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help(L("Refresh"))
            .accessibilityLabel(L("Refresh"))
            .disabled(self.refreshing)

            Toggle(L("Show in menu"), isOn: self.$isEnabled)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .help(L("Show in menu. Does not change which providers the CLI reads."))
        }
        .padding(.vertical, 2)
    }

    private var detailSubtitle: String {
        let lines = self.subtitle.split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.count >= 2 else { return self.subtitle }
        let first = lines[0]
        let rest = lines.dropFirst().joined(separator: "\n")
        let tail = rest.trimmingCharacters(in: .whitespacesAndNewlines)
        if tail.isEmpty {
            return String(first)
        }
        return "\(first) • \(tail)"
    }
}

@MainActor
private struct ProviderDetailBrandIcon: View {
    let brand: NSImage?

    var body: some View {
        if let brand {
            Image(nsImage: brand)
                .resizable()
                .scaledToFit()
                .frame(width: 28, height: 28)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        } else {
            Image(systemName: "circle.dotted")
                .font(.system(size: 24, weight: .regular))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }
}

struct ProviderMetricInlineRow: View {
    let metric: UsageMenuCardView.Model.Metric
    let title: String
    let progressColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            let presentation = self.metric.linePresentation(title: self.title)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(presentation.titleText)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .layoutPriority(1)
                Spacer(minLength: 8)
                if let resetText = presentation.resetText {
                    Text(resetText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            UsageProgressBar(
                percent: self.metric.percent,
                tint: self.progressColor,
                accessibilityLabel: self.metric.percentStyle.accessibilityLabel,
                pacePercent: self.metric.pacePercent,
                paceOnTop: self.metric.paceOnTop,
                warningMarkerPercents: self.metric.warningMarkerPercents,
                workdayMarkerPercents: self.metric.workdayMarkerPercents,
                workdayTickAppearance: self.metric.workdayTickAppearance)
                .frame(maxWidth: .infinity)

            if let metaText = presentation.metaText {
                Text(metaText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            if let detail = self.metric.detailText, !detail.isEmpty {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 2)
    }
}

struct ProviderMetricInlineTextRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            if !self.title.isEmpty {
                Text(self.title)
                    .font(.subheadline.weight(.semibold))
            }
            Spacer(minLength: 8)
            Text(self.value)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }
}
