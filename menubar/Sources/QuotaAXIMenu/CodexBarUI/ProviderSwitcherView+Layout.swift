import AppKit

extension ProviderSwitcherView {
    static func switcherRowCount(
        width: CGFloat,
        count: Int,
        maxAllowedSegmentWidth: CGFloat,
        stackedIcons: Bool) -> Int
    {
        guard count > 1 else { return 1 }
        let maxRows = min(4, count)
        let fourRowThreshold = 15
        let minimumComfortableAverage: CGFloat = stackedIcons ? 50 : 54
        if count >= fourRowThreshold { return maxRows }
        if maxAllowedSegmentWidth >= minimumComfortableAverage { return 1 }

        for rows in 2...maxRows {
            let perRow = self.layoutCount(for: count, rows: rows)
            let outerPadding = self.switcherOuterPadding(for: width, count: perRow, minimumGap: 1)
            let allowedWidth = self.maxAllowedUniformSegmentWidth(
                for: width,
                count: perRow,
                outerPadding: outerPadding,
                minimumGap: 1)
            if allowedWidth >= minimumComfortableAverage { return rows }
        }

        return maxRows
    }

    static func layoutCount(for count: Int, rows: Int) -> Int {
        guard rows > 0 else { return count }
        return Int(ceil(Double(count) / Double(rows)))
    }

    static func splitRows(for buttons: [NSButton], rowCount: Int) -> [[NSButton]] {
        guard rowCount > 1 else { return [buttons] }
        let base = buttons.count / rowCount
        let extra = buttons.count % rowCount
        var rows: [[NSButton]] = []
        var start = 0
        for index in 0..<rowCount {
            let size = base + (index < extra ? 1 : 0)
            if size == 0 {
                rows.append([])
                continue
            }
            let end = min(buttons.count, start + size)
            rows.append(Array(buttons[start..<end]))
            start = end
        }
        return rows
    }

    static func switcherButtonHeight(stackedIcons: Bool, rowCount: Int) -> CGFloat {
        guard stackedIcons else { return 30 }
        return rowCount >= 3 ? 39 : 36
    }

    static func switcherOuterPadding(
        for width: CGFloat,
        count: Int,
        minimumGap: CGFloat,
        requiredSegmentWidth: CGFloat? = nil) -> CGFloat
    {
        // Align with the card's left/right content grid when possible.
        let preferred: CGFloat = 16
        let reduced: CGFloat = 10
        let minimal: CGFloat = 6

        func averageButtonWidth(outerPadding: CGFloat) -> CGFloat {
            let available = width - outerPadding * 2 - minimumGap * CGFloat(max(0, count - 1))
            guard count > 0 else { return 0 }
            return available / CGFloat(count)
        }

        // Only sacrifice padding when we'd otherwise squeeze buttons into unreadable widths.
        let minimumComfortableAverage: CGFloat = count >= 5 ? 50 : 54

        func fits(outerPadding: CGFloat) -> Bool {
            if let requiredSegmentWidth {
                let allowedWidth = self.maxAllowedUniformSegmentWidth(
                    for: width,
                    count: count,
                    outerPadding: outerPadding,
                    minimumGap: minimumGap)
                let evenAllowedWidth = allowedWidth.truncatingRemainder(dividingBy: 2) == 0
                    ? allowedWidth
                    : allowedWidth - 1
                let desiredWidth = ceil(requiredSegmentWidth)
                let evenDesiredWidth = desiredWidth.truncatingRemainder(dividingBy: 2) == 0
                    ? desiredWidth
                    : desiredWidth + 1
                return evenAllowedWidth >= evenDesiredWidth
            }
            return averageButtonWidth(outerPadding: outerPadding) >= minimumComfortableAverage
        }

        if fits(outerPadding: preferred) { return preferred }
        if fits(outerPadding: reduced) { return reduced }
        return minimal
    }

    static func maxAllowedUniformSegmentWidth(
        for totalWidth: CGFloat,
        count: Int,
        outerPadding: CGFloat,
        minimumGap: CGFloat) -> CGFloat
    {
        guard count > 0 else { return 0 }
        let available = totalWidth -
            outerPadding * 2 -
            minimumGap * CGFloat(max(0, count - 1))
        guard available > 0 else { return 0 }
        return floor(available / CGFloat(count))
    }
}
