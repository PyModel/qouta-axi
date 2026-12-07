import AppKit
import QuotaMenuCore
import XCTest

@testable import QuotaAXIMenu

final class QuotaDisplayTests: XCTestCase {
  @MainActor
  func testBadgeChoiceIsIndependentOfVisibleCardRowsAndSurvivesRelaunch() throws {
    let suite = "test.quota-display.\(UUID())"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let settings = QuotaDisplaySettings(defaults: defaults)
    let now = Date.now
    let groups = try SampleQuota.report(at: now).providerGroups
    settings.options.badgeWindows["claude"] = "five_hour"
    settings.setUsageItemVisible(
      false, itemID: QuotaDisplayOptions.metric("five_hour"), for: "claude")
    settings.setProviderVisible(false, id: "cursor")
    settings.options.showPercent = false
    let loaded = QuotaDisplaySettings(defaults: defaults)
    XCTAssertEqual(loaded.options, settings.options)
    let visible = loaded.options.groups(for: groups)
    XCTAssertEqual(visible.map(\.id), ["claude", "codex", "minimax", "copilot"])
    let claude = try XCTUnwrap(visible.first)
    XCTAssertEqual(claude.summary(at: now), "5-hour: 82% remaining")
    var snapshot = QuotaMenuSnapshot(
      groups: visible, status: "Fixture", timestamp: now, refreshing: false, display: loaded.options
    )
    XCTAssertEqual(
      UsageMenuCardView.Model.lanes(for: claude, snapshot: snapshot)[0].metrics.map(\.id),
      ["seven_day"])
    XCTAssertEqual(
      UsageMenuCardView.Model.lanes(for: visible[1], snapshot: snapshot)[0].metrics.map(\.id),
      ["five_hour", "weekly"])
    loaded.restoreDefaultUsageItemVisibility(for: "claude")
    snapshot.display = loaded.options
    XCTAssertEqual(
      UsageMenuCardView.Model.lanes(for: claude, snapshot: snapshot)[0].metrics.map(\.id),
      ["five_hour", "seven_day"])
    XCTAssertEqual(loaded.options.badgeWindows["claude"], "five_hour")
    XCTAssertTrue(loaded.options.hiddenProviders.contains("cursor"))
    XCTAssertEqual(QuotaDisplaySettings(defaults: nil).options, QuotaDisplayOptions())
  }

  @MainActor
  func testExplicitBadgeWindowNeverSubstitutesAnotherReading() throws {
    let data = #"""
      {"schemaVersion":6,"generatedAt":"2030-01-01T00:00:00Z","providers":[{
        "provider":"minimax","state":{"status":"fresh","stale":false,"untrustedWindowIds":["bad"]},
        "windows":[{"id":"a","label":"A","percentRemaining":72},{"id":"bad","label":"Bad","percentRemaining":20},
          {"id":"share","label":"Share","shareOf":"weekly","percentRemaining":70},
          {"id":"expired","label":"Expired","resetsAt":"2029-01-01T00:00:00Z","percentRemaining":30}]}]}
      """#
    let report = try QuotaReport.decode(Data(data.utf8))
    var group = try XCTUnwrap(report.providerGroups.first)
    XCTAssertNil(group.reading(at: report.generatedAt))
    group.badgeWindowID = "a"
    XCTAssertEqual(group.summary(at: report.generatedAt), "A: 72% remaining")
    for id in ["share", "bad", "missing", "expired"] {
      group.badgeWindowID = id
      XCTAssertNil(group.reading(at: report.generatedAt), id)
    }
  }

  @MainActor
  func testSettingsCanRecoverAllHiddenProvidersAtBothMenuHeights() throws {
    _ = NSApplication.shared
    let settings = QuotaDisplaySettings(defaults: nil)
    let groups = try SampleQuota.report(at: .now).providerGroups
    for group in groups { settings.setProviderVisible(false, id: group.id) }
    let visible = settings.options.groups(for: groups)
    XCTAssertTrue(visible.isEmpty)
    let snapshot = QuotaMenuSnapshot(
      groups: visible, status: "Fixture", timestamp: .now, refreshing: false)
    for budget: CGFloat in [300, 480] {
      let presenter = QuotaStatusMenu()
      presenter.prepare(snapshot, heightBudget: budget)
      var opened = false
      presenter.onSettings = { opened = true }
      let menu = presenter.menu
      let host = budget == 300 ? try XCTUnwrap(menu.item(withTitle: "Providers")?.submenu) : menu
      let settingsItem = try XCTUnwrap(host.item(withTitle: "Settings…"))
      XCTAssertFalse(settingsItem.isHidden)
      XCTAssertTrue(settingsItem.isEnabled)
      host.performActionForItem(at: host.index(of: settingsItem))
      XCTAssertTrue(opened)
    }
    settings.setProviderVisible(true, id: "minimax")
    XCTAssertEqual(settings.options.groups(for: groups).map(\.id), ["minimax"])
  }
}
