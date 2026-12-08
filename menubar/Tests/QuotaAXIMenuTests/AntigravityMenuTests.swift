import AppKit
import QuotaMenuCore
import XCTest

@testable import QuotaAXIMenu

final class AntigravityMenuTests: XCTestCase {
  private func snapshot() throws -> QuotaMenuSnapshot {
    let data = #"""
      {"schemaVersion":6,"generatedAt":"2030-12-07T18:00:00Z","providers":[{
        "provider":"agy","state":{"status":"fresh","stale":false},"windows":[
          {"id":"gemini_5h","label":"Gemini 5-hour","percentRemaining":96,"resetsAt":"2030-12-07T22:34:00Z"},
          {"id":"gemini_weekly","label":"Gemini weekly","percentRemaining":19,"resetsAt":"2030-12-12T21:10:00Z"},
          {"id":"claude_gpt_5h","label":"Claude/GPT 5-hour","percentRemaining":100},
          {"id":"claude_gpt_weekly","label":"Claude/GPT weekly","percentRemaining":100}],
        "quotaSemantics":{"effectiveAvailability":[
          {"scope":"gemini","status":"known","boundedBy":["gemini_5h","gemini_weekly"],"effectivePercentRemaining":19},
          {"scope":"claude_gpt","status":"known","boundedBy":["claude_gpt_5h","claude_gpt_weekly"],"effectivePercentRemaining":100}]}}]}
      """#
    let report = try QuotaReport.decode(Data(data.utf8))
    return .init(groups: report.providerGroups, status: "Fixture", timestamp: report.generatedAt, refreshing: false)
  }

  @MainActor
  func testAntigravityBadgeAndSwitcherNameTheSelectedWindow() throws {
    _ = NSApplication.shared
    var snapshot = try snapshot()
    let menu = QuotaStatusMenu()
    menu.prepare(snapshot, heightBudget: 760)
    let tile = try XCTUnwrap((menu.menu.items.first?.view as? ProviderSwitcherView)?.subviews.compactMap { $0 as? NSButton }.last)
    let badge = QuotaStatusBadge()
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    defer { NSStatusBar.system.removeStatusItem(item) }
    func paint() {
      badge.apply(menu.statusProvider(in: snapshot.groups), to: item, showUsage: true, status: "Fixture", at: snapshot.timestamp)
    }
    paint()
    XCTAssertEqual(item.button?.title, " 19%")
    XCTAssertEqual(tile.accessibilityValue() as? String, "Gemini weekly: 19% remaining")
    snapshot.groups[0].badgeWindowID = "gemini_5h"
    menu.update(snapshot)
    paint()
    XCTAssertEqual(item.button?.title, " 96%")
    XCTAssertEqual(tile.accessibilityValue() as? String, "Gemini 5-hour: 96% remaining")
  }

  @MainActor
  func testAntigravityFourRowsFitWithRoomButScrollOnShortScreen() throws {
    _ = NSApplication.shared
    let menu = QuotaStatusMenu()
    let snap = try snapshot()
    for budget: CGFloat in [760, 300] {
      menu.prepare(snap, heightBudget: budget)
      let scroll = try XCTUnwrap(menu.menu.items.compactMap { $0.view as? NSScrollView }.first)
      XCTAssertEqual(scroll.scrollerStyle, .overlay)
      XCTAssertEqual(scroll.verticalScroller?.controlSize, .mini)
      XCTAssertTrue(scroll.autohidesScrollers)
      let document = try XCTUnwrap(scroll.documentView)
      if budget == 760 { XCTAssertLessThanOrEqual(document.bounds.height, scroll.contentSize.height) }
      else { XCTAssertGreaterThan(document.bounds.height, scroll.contentSize.height) }
      XCTAssertLessThanOrEqual(menu.menu.size.height, budget)
    }
  }
}
