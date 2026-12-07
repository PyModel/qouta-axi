import Foundation
import QuotaMenuCore
import XCTest

final class QuotaReportTests: XCTestCase {
  private let stamp = "2026-12-07T09:00:00.000Z"

  func testPinnedReadingUsesPublishedGlobalScopeAndExpiresWithItsBound() throws {
    let report = try report(
      """
      {"provider":"claude","windows":[
        {"id":"s","label":"5-hour","percentRemaining":83,"resetsAt":"2026-12-07T12:00:00Z"},
        {"id":"w","label":"Weekly","percentRemaining":63}],
       "state":{"status":"fresh","stale":false},
       "quotaSemantics":{"effectiveAvailability":[
         {"scope":"all_models","status":"known","effectivePercentRemaining":63,"boundedBy":["s","w"]},
         {"scope":"model:opus","status":"known","effectivePercentRemaining":90,"boundedBy":["s"]}]}}
      """)
    let claude = try XCTUnwrap(report.configuredProviders.first)
    XCTAssertEqual(claude.reading(at: report.generatedAt)?.amount, "63%")
    let reset = try XCTUnwrap(report.nextReset(after: report.generatedAt))
    XCTAssertNil(claude.reading(at: reset))
    XCTAssertNil(report.nextReset(after: reset))
  }

  func testMiniMaxBadgeUsesTheOnlyReportedModelWindowAsAScopedReading() throws {
    let snapshot = try report(
      #"""
      {"provider":"minimax","state":{"status":"fresh","stale":false},"windows":[
        {"id":"model:general:7d","label":"general 7d","percentRemaining":89,"resetsAt":"2026-12-14T09:00:00Z"}],
       "quotaSemantics":{"effectiveAvailability":[{"scope":"model:general","status":"known",
         "boundedBy":["model:general:7d"],"effectivePercentRemaining":89}]}}
      """#)
    let group = try XCTUnwrap(snapshot.providerGroups.first)
    XCTAssertEqual(group.reading(at: snapshot.generatedAt)?.compact, "89%")
    XCTAssertEqual(group.summary(at: snapshot.generatedAt), "general 7d: 89% remaining")
    XCTAssertNil(group.reading(at: try XCTUnwrap(snapshot.nextReset(after: snapshot.generatedAt))))
  }

  func testUnknownGlobalScopeCannotFallBackToAnIndependentWindow() throws {
    let report = try report(
      """
      {"provider":"claude","windows":[{"id":"s","label":"5-hour","percentRemaining":83}],
       "state":{"status":"fresh","stale":false},
       "quotaSemantics":{"effectiveAvailability":[
         {"scope":"all_models","status":"unknown","boundedBy":["s"]}]}}
      """)
    XCTAssertNil(report.providers.first?.reading(at: report.generatedAt))
  }

  func testStaleSingleWindowIsLabeledButUsedShareAndUntrustedWindowsAreNotPinned() throws {
    let report = try report(
      """
      {"provider":"cursor","windows":[{"id":"cycle","label":"Cycle","percentRemaining":26}],
       "state":{"status":"stale","stale":true}},
      {"provider":"kimi","windows":[{"id":"slice","label":"Used share","percentRemaining":81,"shareOf":"cycle"}],
       "state":{"status":"fresh","stale":false}},
      {"provider":"codex","windows":[{"id":"s","label":"5-hour","percentRemaining":83}],
       "state":{"status":"fresh","stale":false,"untrustedWindowIds":["s"]}}
      """)
    XCTAssertEqual(
      report.providers.map { $0.reading(at: report.generatedAt)?.compact }, ["~26%", nil, nil])
    XCTAssertEqual(report.providers.first?.reading(at: report.generatedAt)?.scope, "Cycle")
  }

  func testMissingLanesAreFoldedWithoutHidingPresentFailuresOrMergingAccounts() throws {
    let report = try report(
      """
      {"provider":"codex","accountKey":"one","windows":[],"state":{"status":"fresh","stale":false}},
      {"provider":"claude","notSetUp":true,"windows":[],"state":{"status":"auth_required","stale":false}},
      {"provider":"codex","accountKey":"two","windows":[],"state":{"status":"error","stale":false}},
      {"provider":"cursor","windows":[],"state":{"status":"unavailable","stale":false,"reason":"keychain_access_required"}}
      """, version: 6)
    XCTAssertEqual(report.configuredProviders.map(\.provider), ["codex", "codex", "cursor"])
    XCTAssertEqual(report.configuredProviders.last?.state.issue, "Keychain access needed")
  }

  func testSwitcherGroupsKeepFirstAppearanceAndNeverCombineAccountReadings() throws {
    let report = try report(
      """
      {"provider":"minimax","windows":[{"id":"p","label":"Prompts","percentRemaining":98}],
       "state":{"status":"fresh","stale":false}},
      {"provider":"claude","windows":[{"id":"a","label":"Weekly","percentRemaining":67}],
       "state":{"status":"fresh","stale":false}},
      {"provider":"minimax","windows":[{"id":"b","label":"Prompts","percentRemaining":13}],
       "state":{"status":"fresh","stale":false}}
      """)
    let groups = report.providerGroups
    XCTAssertEqual(groups.map(\.id), ["minimax", "claude"])
    XCTAssertEqual(
      groups.first?.lanes.map { $0.reading(at: report.generatedAt)?.percent }, [98, 13])
    XCTAssertNil(groups.first?.reading(at: report.generatedAt))
    XCTAssertEqual(groups.first?.summary(at: report.generatedAt), "2 accounts")
    XCTAssertEqual(groups.last?.reading(at: report.generatedAt)?.percent, 67)
  }

  func testOnlyTrustedRemainingWindowsProduceBarsIncludingAnExactZero() throws {
    let report = try report(
      """
      {"provider":"claude","windows":[
        {"id":"empty","label":"Empty","percentRemaining":0},
        {"id":"shared","label":"Share","percentRemaining":12,"shareOf":"empty"},
        {"id":"untrusted","label":"Untrusted","percentRemaining":30},
        {"id":"expired","label":"Expired","percentRemaining":44,"resetsAt":"2026-12-07T08:00:00Z"},
        {"id":"unknown","label":"Unknown","percentUsed":60}],
       "state":{"status":"fresh","stale":false,"untrustedWindowIds":["untrusted"]}}
      """)
    let lane = try XCTUnwrap(report.providers.first)
    XCTAssertEqual(
      lane.windows.map { lane.remainingPercent(in: $0, at: report.generatedAt) },
      [0, nil, nil, nil, nil])
  }

  func testInvalidSchemaAndPayloadNeverBecomeEmptySuccess() {
    XCTAssertThrowsError(try report("", version: 99)) {
      XCTAssertEqual($0 as? QuotaReadError, .unsupportedSchema)
    }
    XCTAssertThrowsError(try QuotaReport.decode(Data("{}".utf8))) {
      XCTAssertEqual($0 as? QuotaReadError, .invalidOutput)
    }
  }

  func testFractionalPercentagesNeverRoundToExhaustedOrFull() {
    XCTAssertEqual(quotaPercent(0.003), "<0.1%")
    XCTAssertEqual(quotaPercent(99.999), ">99.9%")
    XCTAssertEqual(quotaPercent(0), "0%")
    XCTAssertNil(quotaPercent(101))
  }

  private func report(_ providers: String, version: Int = 5) throws -> QuotaReport {
    try QuotaReport.decode(
      Data(
        """
        {"generatedAt":"\(stamp)","schemaVersion":\(version),"providers":[\(providers)]}
        """.utf8))
  }
}
