import QuotaMenuCore
import SwiftUI
import XCTest

@testable import QuotaAXIMenu

final class SettingsAppearanceTests: XCTestCase {
  @MainActor
  func testColorsPanelStaysBesideSwatchOnItsOwnScreen() {
    let screen = NSRect(x: -1440, y: 80, width: 1440, height: 850)
    let size = NSSize(width: 260, height: 440)
    for anchor in [
      NSRect(x: -1400, y: 255, width: 44, height: 24),
      NSRect(x: -85, y: 890, width: 44, height: 24),
    ] {
      let frame = NSRect(
        origin: BarColorWell.origin(for: size, beside: anchor, in: screen), size: size)
      XCTAssertTrue(screen.contains(frame))
      XCTAssertTrue(frame.minX == anchor.maxX + 8 || frame.maxX == anchor.minX - 8)
      XCTAssertGreaterThan(frame.maxY, anchor.minY)
      XCTAssertLessThan(frame.minY, anchor.maxY)
    }
    let narrow = NSRect(x: 0, y: 0, width: 500, height: 900)
    let anchor = NSRect(x: 230, y: 550, width: 44, height: 24)
    let frame = NSRect(
      origin: BarColorWell.origin(for: size, beside: anchor, in: narrow), size: size)
    XCTAssertTrue(narrow.contains(frame))
    XCTAssertEqual(frame.maxY, anchor.minY - 8)
  }

  @MainActor
  func testExistingPreferencesGainDisplayDefaultsWithoutLosingHiddenProviders() throws {
    let suite = "test.refined-settings.\(UUID())"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    defaults.set(
      ["hiddenProviders": ["cursor"], "showPercent": false] as [String: Any],
      forKey: "quotaDisplayOptions.v1")
    let settings = QuotaDisplaySettings(defaults: defaults)
    XCTAssertTrue(settings.options.showResetTimes && settings.options.showUsageBars)
    settings.options.showResetTimes = false
    settings.options.showUsageBars = false
    let restored = QuotaDisplaySettings(defaults: defaults).options
    XCTAssertFalse(restored.showResetTimes || restored.showUsageBars || restored.showPercent)
    XCTAssertEqual(restored.hiddenProviders, ["cursor"])
  }

  @MainActor
  func testChosenBarColorIsScopedPersistedAndResettable() throws {
    let suite = "test.bar-color.\(UUID())"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let settings = QuotaDisplaySettings(defaults: defaults)
    let now = Date.now
    let groups = try SampleQuota.report(at: now).providerGroups
    let claude = try XCTUnwrap(groups.first { $0.id == "claude" })
    let codex = try XCTUnwrap(groups.first { $0.id == "codex" })
    settings.options.setBarColor(SettingsInk.rgb(0x5188CA), for: claude.id)
    settings.options.setBarColor(.black, for: codex.id)
    let options = QuotaDisplaySettings(defaults: defaults).options
    XCTAssertEqual(options.barColors, ["claude": 0x5188CA, "codex": 0])
    let snapshot = QuotaMenuSnapshot(
      groups: groups, status: "Fixture", timestamp: now, refreshing: false, display: options)
    let lane = try XCTUnwrap(UsageMenuCardView.Model.lanes(for: claude, snapshot: snapshot).first)
    XCTAssertEqual(lane.progressColor, SettingsInk.rgb(0x5188CA))
    settings.options.barColors.removeValue(forKey: claude.id)
    XCTAssertEqual(QuotaDisplaySettings(defaults: defaults).options.barColors, ["codex": 0])
    XCTAssertEqual(
      settings.options.barColor(for: claude.id), Color(nsColor: QuotaPalette.tint(for: claude.id)))
  }

  @MainActor
  func testDropdownPresentationChangesDoNotChangeReadingsOrSuppressExpiryWarnings() throws {
    let now = Date.now
    let group = try XCTUnwrap(SampleQuota.report(at: now).providerGroups.first)
    var snapshot = QuotaMenuSnapshot(
      groups: [group], status: "Fixture", timestamp: now, refreshing: false)
    func lane() throws -> UsageMenuCardView.Model {
      try XCTUnwrap(UsageMenuCardView.Model.lanes(for: group, snapshot: snapshot).first)
    }
    let initial = try lane()
    XCTAssertTrue(initial.showUsageBars)
    XCTAssertNotNil(initial.metrics.first?.resetText)
    snapshot.display.showUsageBars = false
    snapshot.display.showResetTimes = false
    let changed = try lane()
    XCTAssertFalse(changed.showUsageBars)
    XCTAssertTrue(changed.metrics.allSatisfy { $0.resetText == nil })
    XCTAssertEqual(initial.metrics.map(\.percentLabel), changed.metrics.map(\.percentLabel))
    XCTAssertEqual(group.reading(at: now)?.compact, "64%")
    snapshot.timestamp = now.addingTimeInterval(7 * 24 * 3600)
    let expired = try lane()
    XCTAssertTrue(expired.metrics.isEmpty)
    guard case .text(_, let detail, let reset) = expired.entries.first else {
      return XCTFail("Missing expired window")
    }
    XCTAssertEqual(detail, "Reset passed; refresh to read")
    XCTAssertNil(reset)
  }
}
