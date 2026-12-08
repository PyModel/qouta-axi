import AppKit
import QuotaMenuCore
import XCTest

@testable import QuotaAXIMenu

final class QuotaPanelTests: XCTestCase {
  @MainActor
  func testFourTabSwitcherMatchesCodexBarReferenceFrames() async throws {
    _ = NSApplication.shared
    let rows = ["claude", "agy", "minimax"].map {
      #"{"provider":"\#($0)","state":{"status":"fresh","stale":false},"windows":[]}"#
    }.joined(separator: ",")
    let json = #"{"schemaVersion":6,"generatedAt":"2030-01-01T00:00:00Z","providers":[\#(rows)]}"#
    let groups = try QuotaReport.decode(Data(json.utf8)).providerGroups
    let presenter = QuotaStatusMenu()
    presenter.prepare(
      .init(groups: groups, status: "Fixture", timestamp: .now),
      heightBudget: 480)
    let grid = try XCTUnwrap(presenter.menu.items.first?.view as? ProviderSwitcherView)
    let window = NSWindow(
      contentRect: grid.frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.contentView = grid
    grid.layoutSubtreeIfNeeded()
    // Four reference segments at the fixed 310 pt menu width.
    let scale = window.backingScaleFactor
    let xs: [CGFloat] = [16, 87 + 1.0 / 3, 156 + 2.0 / 3, 226]
    let widths: [CGFloat] = [70, 68, 68, 68]
    XCTAssertEqual(grid.bounds.size, NSSize(width: 310, height: 36))
    XCTAssertEqual(
      tiles(in: grid).map(\.frame),
      zip(xs, widths).map { x, width in
        NSRect(x: (x * scale).rounded() / scale, y: 0, width: width, height: 36)
      })
  }

  @MainActor
  func testEverySupportedProviderLoadsAnSVGTemplate() async throws {
    let marks = ProviderMarks()
    for id in try providerIDs() {
      let image = try XCTUnwrap(marks.template(for: id), id)
      XCTAssertTrue(image.isTemplate, id)
      XCTAssertGreaterThan(image.size.width, 0, id)
      XCTAssertGreaterThan(image.size.height, 0, id)
    }
  }

  @MainActor
  func testLoadingBadgeStaysClickableAndRestoresTheBadgeAfterTheRead() throws {
    _ = NSApplication.shared
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    defer { NSStatusBar.system.removeStatusItem(item) }
    let badge = QuotaStatusBadge()
    let button = try XCTUnwrap(item.button)
    let provider = try XCTUnwrap(sample().groups.first)
    for showUsage in [true, false] {
      func paint(_ activity: QuotaReadActivity, group: QuotaProviderGroup? = nil, reduceMotion: Bool = false) {
        badge.apply(group, to: item, showUsage: showUsage, status: "Fixture", activity: activity,
                    at: .now, reduceMotion: reduceMotion)
      }
      paint(.loading)
      let width = item.length
      let spinner = try XCTUnwrap(button.subviews.compactMap { $0 as? NSProgressIndicator }.first)
      XCTAssertTrue(spinner.isIndeterminate)
      button.layoutSubtreeIfNeeded()
      XCTAssertGreaterThan(spinner.frame.width, 0)
      XCTAssertNil(spinner.hitTest(.init(x: spinner.frame.midX, y: spinner.frame.midY)))
      XCTAssertNil(button.toolTip)
      XCTAssertEqual(button.title, "")
      paint(.loading)
      XCTAssertTrue(button.subviews.compactMap { $0 as? NSProgressIndicator }.elementsEqual([spinner]))
      paint(.idle)
      XCTAssertNil(spinner.superview)
      XCTAssertEqual(button.title, showUsage ? " —" : "")
      XCTAssertNotNil(button.image)
      paint(.loading, reduceMotion: true)
      XCTAssertFalse(button.subviews.contains { $0 is NSProgressIndicator })
      XCTAssertEqual(button.title, "")
      XCTAssertNotNil(button.image)
      paint(.idle, group: provider)
      paint(.refreshing, group: provider)
      XCTAssertEqual(button.title, showUsage ? " 64%" : "")
      XCTAssertEqual(item.length, width)
      XCTAssertFalse(button.subviews.contains { $0 is NSProgressIndicator })
    }
  }

  @MainActor
  func testColdReadRefreshAndFailureDoNotMoveNativeRows() async throws {
    _ = NSApplication.shared
    let report = try sample()
    var waiting = report
    waiting.groups = []
    waiting.status = QuotaLoadingLabel.title
    waiting.activity = .loading
    for budget: CGFloat in [480, 300] {
      let layout = QuotaStatusMenu()
      layout.prepare(waiting, heightBudget: budget)
      let menu = layout.menu
      let refresh = try XCTUnwrap(menu.item(withTitle: "Refresh"))
      let size = menu.size
      let anchorItem = try XCTUnwrap(menu.items.first)
      XCTAssertFalse(refresh.isEnabled)
      XCTAssertTrue(descend(try viewport(in: menu)).contains { $0 is MenuHostingView<QuotaLoadingLabel> })
      layout.update(report)
      XCTAssertEqual(menu.size, size)
      XCTAssertTrue(menu.items.first === anchorItem, "Replacing the anchor ends menu tracking")
      let switcher = try XCTUnwrap(anchorItem.view as? ProviderSwitcherView)
      XCTAssertEqual(
        tiles(in: switcher).compactMap { $0.accessibilityLabel() },
        ["Overview"] + report.groups.map(\.name))
      let card = try viewport(in: menu)
      XCTAssertTrue(refresh.isEnabled)
      XCTAssertEqual(layout.selection, "claude")
      XCTAssertEqual(try detailLanes(in: card).map(\.providerName), ["Claude"])
      var refreshing = report
      refreshing.activity = .refreshing
      layout.update(refreshing)
      XCTAssertEqual(menu.size, size)
      XCTAssertTrue(menu.items.first?.view === switcher)
      XCTAssertTrue(try viewport(in: menu) === card)
      XCTAssertFalse(refresh.isEnabled)
      var failure = waiting
      failure.activity = .idle
      failure.message = "Quota read timed out"
      layout.update(failure)
      XCTAssertEqual(menu.size, size)
      let errorCard = try viewport(in: menu)
      XCTAssertTrue(
        try detailLanes(in: errorCard).first?.notes.contains("Quota read timed out") == true)
      XCTAssertTrue(rows(in: errorCard).isEmpty)
      XCTAssertTrue(refresh.isEnabled)
    }
  }

  @MainActor
  func testOverviewAndDetailKeepSwitcherAndActionsAttached() async throws {
    _ = NSApplication.shared
    let layout = QuotaStatusMenu()
    layout.prepare(try sample(), heightBudget: 480)
    let menu = layout.menu
    let switcher = try XCTUnwrap(menu.items.first?.view as? ProviderSwitcherView)
    let refresh = try XCTUnwrap(menu.item(withTitle: "Refresh"))
    let quit = try XCTUnwrap(menu.item(withTitle: "Quit"))
    layout.select(nil)
    let overviewHeight = menu.size.height
    XCTAssertEqual(refresh.keyEquivalent, "r")
    XCTAssertEqual(quit.keyEquivalent, "q")
    let refreshView = try XCTUnwrap(refresh.view as? PersistentRefreshMenuView)
    XCTAssertNil(quit.view)
    var refreshes = 0
    layout.onRefresh = { refreshes += 1 }
    XCTAssertTrue(refreshView.accessibilityPerformPress())
    XCTAssertEqual(refreshes, 1)

    layout.select("minimax")
    let card = try viewport(in: menu)
    XCTAssertLessThan(menu.size.height, overviewHeight)
    let lane = try XCTUnwrap(try detailLanes(in: card).first)
    let metric = try XCTUnwrap(lane.metrics.first)
    XCTAssertEqual(metric.linePresentation(title: metric.title).titleText, "Prompts 98% left")
    XCTAssertEqual(metric.percent, 98)
    XCTAssertTrue(metric.resetText?.hasPrefix("Resets ") == true)
    XCTAssertEqual(card.contentView.bounds.origin.y, 0)
    layout.select(nil)
    XCTAssertEqual(menu.size.height, overviewHeight)
    XCTAssertTrue(menu.items.first?.view === switcher)
    XCTAssertTrue(menu.item(withTitle: "Refresh") === refresh)
    XCTAssertTrue(menu.item(withTitle: "Quit") === quit)
    let overview = try viewport(in: menu)
    let cards = rows(in: overview)
    XCTAssertEqual(
      cards.compactMap { $0.accessibilityLabel() },
      ["Claude", "Codex", "Cursor", "MiniMax", "Copilot"])
    XCTAssertGreaterThan(try XCTUnwrap(overview.documentView).bounds.height, overview.bounds.height)
    XCTAssertTrue(try XCTUnwrap(cards.last).accessibilityPerformPress())
    await drainMenuActions()
    XCTAssertEqual(layout.selection, "copilot")
    XCTAssertEqual(try detailLanes(in: viewport(in: menu)).first?.issue, "Authentication required")
  }

  @MainActor
  func testAllProvidersFitInGridAndRemainReachableInNativeSubmenu() async throws {
    _ = NSApplication.shared
    let ids = try providerIDs()
    let now = Date.now
    let providers = ids.map { id in
      #"{"provider":"\#(id)","state":{"status":"fresh","stale":false},"windows":[]}"#
    }.joined(separator: ",")
    let json =
      #"{"schemaVersion":5,"generatedAt":"\#(now.ISO8601Format())","providers":[\#(providers)]}"#
    let report = try QuotaReport.decode(Data(json.utf8))
    let layout = QuotaStatusMenu()
    let snapshot = QuotaMenuSnapshot(
      groups: report.providerGroups, status: "Sample data", timestamp: now)
    var waiting = snapshot
    waiting.groups = []
    waiting.activity = .loading
    layout.prepare(waiting, heightBudget: 300)
    let menu = layout.menu
    let coldSize = menu.size
    layout.update(snapshot)
    XCTAssertEqual(menu.size, coldSize)
    let switcher = try XCTUnwrap(menu.items.first?.view as? ProviderSwitcherView)
    switcher.layoutSubtreeIfNeeded()
    let tiles = tiles(in: switcher)
    let titles = ["Overview"] + report.providerGroups.map(\.name)
    XCTAssertEqual(tiles.compactMap { $0.accessibilityLabel() }, titles)
    XCTAssertTrue(tiles.allSatisfy { switcher.bounds.contains($0.frame) })
    XCTAssertEqual(Set(tiles.map { $0.frame.minY }).count, 4)
    XCTAssertNil(tiles.first?.enclosingScrollView)
    XCTAssertTrue(tiles.allSatisfy { $0.refusesFirstResponder && $0.focusRingType == .none })
    XCTAssertLessThanOrEqual(menu.size.height, 300)
    let card = try viewport(in: menu)
    XCTAssertGreaterThan(try XCTUnwrap(card.documentView).bounds.height, card.bounds.height)

    let submenu = try XCTUnwrap(menu.item(withTitle: "Providers")?.submenu)
    layout.menuNeedsUpdate(submenu)
    XCTAssertEqual(submenu.items.dropLast(2).map(\.title), titles)
    XCTAssertTrue(submenu.items[submenu.items.count - 2].isSeparatorItem)
    XCTAssertEqual(submenu.items.last?.title, "Settings…")
    var opened = false
    layout.onOpenSelectedProvider = { opened = true }
    submenu.performActionForItem(at: ids.count)
    XCTAssertTrue(opened)
    layout.releasePresentation()
    layout.prepare(snapshot, heightBudget: 300)
    XCTAssertEqual(try detailLanes(in: viewport(in: menu)).first?.providerName, titles.last)
  }

  @MainActor
  func testAccountDetailsDoNotMergeWindowsOrDropUnavailableLane() async throws {
    _ = NSApplication.shared
    let json = #"""
      {"schemaVersion":5,"generatedAt":"2030-01-01T00:00:00Z","providers":[
        {"provider":"codex","accountKey":"a","state":{"status":"fresh","stale":false},"windows":[{"id":"session","label":"Session","percentRemaining":75}]},
        {"provider":"codex","accountKey":"b","state":{"status":"error","stale":false},"windows":[]}
      ]}
      """#
    let report = try QuotaReport.decode(Data(json.utf8))
    let layout = QuotaStatusMenu()
    layout.prepare(
      .init(
        groups: report.providerGroups, status: "Sample", timestamp: report.generatedAt), heightBudget: 300)
    layout.select("codex")
    let card = try viewport(in: layout.menu)
    let lanes = try detailLanes(in: card)
    XCTAssertEqual(lanes.map(\.account), ["Account 1", "Account 2"])
    XCTAssertEqual(lanes.map { $0.metrics.map(\.percent) }, [[75], []])
    XCTAssertEqual(lanes.last?.issue, "Quota unavailable")
  }

  @MainActor
  func testReferenceButtonsAndShortcutsReachQuotaActions() async throws {
    _ = NSApplication.shared
    let presenter = QuotaStatusMenu()
    var snapshot = try sample()
    presenter.prepare(snapshot, heightBudget: 300)
    let grid = try XCTUnwrap(presenter.menu.items.first?.view as? ProviderSwitcherView)
    let button = try XCTUnwrap(tiles(in: grid).first { $0.accessibilityLabel() == "MiniMax" })
    XCTAssertTrue(button.accessibilityPerformPress())
    await drainMenuActions()
    XCTAssertEqual(presenter.selection, "minimax")

    func key(_ text: String, code: UInt16, modifiers: NSEvent.ModifierFlags) throws -> NSEvent {
      try XCTUnwrap(
        NSEvent.keyEvent(
          with: .keyDown, location: .zero, modifierFlags: modifiers,
          timestamp: 0, windowNumber: 0, context: nil, characters: text,
          charactersIgnoringModifiers: text, isARepeat: false, keyCode: code))
    }
    XCTAssertTrue(
      try presenter.menu.performKeyEquivalent(with: key("1", code: 18, modifiers: .command)))
    await drainMenuActions()
    XCTAssertNil(presenter.selection)
    XCTAssertTrue(try presenter.menu.performKeyEquivalent(with: key("", code: 124, modifiers: [])))
    await drainMenuActions()
    XCTAssertEqual(presenter.selection, "claude")

    var refreshes = 0
    presenter.onRefresh = { refreshes += 1 }
    let commandR = try key("r", code: 15, modifiers: .command)
    XCTAssertTrue(presenter.menu.performKeyEquivalent(with: commandR))
    snapshot.activity = .refreshing
    presenter.update(snapshot)
    XCTAssertTrue(presenter.menu.performKeyEquivalent(with: commandR))
    let refreshRow = try XCTUnwrap(
      presenter.menu.item(withTitle: "Refresh")?.view as? PersistentRefreshMenuView)
    XCTAssertFalse(refreshRow.accessibilityPerformPress())
    XCTAssertEqual(refreshes, 1)
  }

  @MainActor
  func testLastProviderDrivesBadgeAcrossOverviewReopenAndRelaunch() async throws {
    _ = NSApplication.shared
    let suite = "test.last-provider.\(UUID())"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let menu = QuotaStatusMenu(defaults: defaults)
    let snapshot = try sample()
    let badge = QuotaStatusBadge()
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    defer { NSStatusBar.system.removeStatusItem(item) }
    let button = try XCTUnwrap(item.button)
    func paint() {
      badge.apply(
        menu.statusProvider(in: snapshot.groups), to: item, showUsage: true,
        status: snapshot.status, at: snapshot.timestamp)
    }
    menu.onProviderChanged = paint
    menu.prepare(snapshot, heightBudget: 480)
    paint()
    XCTAssertEqual(menu.selection, "claude")
    XCTAssertEqual(button.title, " 64%")
    let width = item.length
    let icon = try XCTUnwrap(button.image)
    XCTAssertEqual(icon.size, NSSize(width: 18, height: 18))
    menu.select("cursor")
    XCTAssertFalse(button.image === icon)
    XCTAssertEqual(button.title, " ~26%")
    XCTAssertNil(button.toolTip)
    XCTAssertTrue(button.accessibilityLabel()?.contains("Cursor:") == true)
    XCTAssertEqual(item.length, width)
    menu.select(nil)
    menu.update(snapshot)
    XCTAssertNil(menu.selection)
    paint()
    XCTAssertEqual(button.title, " ~26%")
    menu.prepare(snapshot, heightBudget: 480)
    XCTAssertEqual(menu.selection, "cursor")

    let relaunched = QuotaStatusMenu(defaults: defaults)
    var empty = snapshot
    empty.groups = []
    relaunched.prepare(empty, heightBudget: 300)
    XCTAssertNil(relaunched.selection)
    var filtered = snapshot
    filtered.groups.removeAll { $0.id == "cursor" }
    relaunched.update(filtered)
    XCTAssertEqual(relaunched.selection, "claude")
    relaunched.update(snapshot)
    XCTAssertEqual(relaunched.selection, "cursor")
    XCTAssertEqual(
      try detailLanes(in: viewport(in: relaunched.menu)).map(\.providerName), ["Cursor"])
  }

  @MainActor
  func testOverviewSubmenuIsAOneTimeDestinationNotARememberedProvider() async throws {
    _ = NSApplication.shared
    let menu = QuotaStatusMenu()
    let snapshot = try sample()
    menu.prepare(snapshot, heightBudget: 480)
    let submenu = try XCTUnwrap(menu.menu.item(withTitle: "Providers")?.submenu)
    submenu.performActionForItem(at: submenu.indexOfItem(withTitle: "MiniMax"))
    menu.prepare(snapshot, heightBudget: 480)
    XCTAssertEqual(menu.selection, "minimax")
    submenu.performActionForItem(at: submenu.indexOfItem(withTitle: "Overview"))
    menu.prepare(snapshot, heightBudget: 480)
    menu.beginTracking()
    XCTAssertNil(menu.selection)
    XCTAssertEqual(menu.statusProvider(in: snapshot.groups)?.id, "minimax")
    menu.endTracking()
    menu.prepare(snapshot, heightBudget: 480)
    XCTAssertEqual(menu.selection, "minimax")
  }

  @MainActor
  func testCardAdapterKeepsStaleFractionAndNeverDrawsShareExpiredOrUntrustedBars() async throws {
    let json = #"""
      {"schemaVersion":6,"generatedAt":"2030-01-01T00:00:00Z","providers":[{
        "provider":"claude","state":{"status":"stale","stale":true,"untrustedWindowIds":["invalid"]},
        "windows":[{"id":"good","label":"Good","percentRemaining":0.04},
        {"id":"share","label":"Share","shareOf":"weekly","percentUsed":15,"percentRemaining":85},
        {"id":"past","label":"Past","resetsAt":"2029-12-31T00:00:00Z","percentRemaining":92},
        {"id":"invalid","label":"Invalid","percentRemaining":33}],
        "credits":{"balances":[{"remaining":18,"unit":"credits"}]}}]}
      """#
    let report = try QuotaReport.decode(Data(json.utf8))
    let snapshot = QuotaMenuSnapshot(
      groups: report.providerGroups, status: "Fixture", timestamp: report.generatedAt)
    let lane = try XCTUnwrap(
      UsageMenuCardView.Model.lanes(for: XCTUnwrap(snapshot.groups.first), snapshot: snapshot).first
    )
    XCTAssertTrue(lane.stale)
    XCTAssertEqual(lane.metrics.map(\.percentLabel), ["<0.1% left"])
    XCTAssertEqual(UsageProgressBar.renderedFillPercent(0.04), 0.04)
    XCTAssertEqual(UsageProgressBar.renderedFillPercent(99.96), 99.96)
    XCTAssertEqual(
      lane.entries.compactMap { entry -> String? in
        if case .text(_, let detail, _) = entry { return detail }
        return nil
      }, ["15% used share of weekly", "Reset passed; refresh to read", "Unavailable"])
    XCTAssertEqual(lane.notes, ["Balance: 18 credits"])
  }

  @MainActor
  private func drainMenuActions() async {
    await withCheckedContinuation { continuation in
      ProviderSwitcherTrackingRunLoopScheduler.schedule { continuation.resume() }
    }
  }

  private func providerIDs() throws -> [String] {
    let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
      .deletingLastPathComponent().deletingLastPathComponent()
    let types = try String(contentsOf: root.appendingPathComponent("src/types.ts"), encoding: .utf8)
    let declaration = try XCTUnwrap(types.range(of: "export const PROVIDER_IDS = ["))
    let entries = try XCTUnwrap(types[declaration.upperBound...].split(separator: "]").first)
    let ids = entries.matches(of: /"([a-z-]+)"/).map { String($0.1) }
    XCTAssertFalse(ids.isEmpty)
    return ids
  }

  private func sample() throws -> QuotaMenuSnapshot {
    let now = Date.now
    return .init(
      groups: try SampleQuota.report(at: now).providerGroups, status: "Sample data", timestamp: now)
  }

  @MainActor
  private func viewport(in menu: NSMenu) throws -> NSScrollView {
    try XCTUnwrap(menu.items.compactMap { $0.view as? NSScrollView }.first)
  }

  @MainActor
  private func tiles(in view: ProviderSwitcherView) -> [NSButton] {
    view.subviews.compactMap { $0 as? NSButton }
  }

  @MainActor
  private func rows(in view: NSView) -> [MenuRowContainerView] {
    descend(view).compactMap { $0 as? MenuRowContainerView }
  }

  @MainActor
  private func detailLanes(in view: NSView) throws -> [UsageMenuCardView.Model] {
    try XCTUnwrap(descend(view).compactMap { $0 as? MenuHostingView<QuotaCardContent> }.first)
      .rootView.lanes
  }

  @MainActor
  private func descend(_ view: NSView) -> [NSView] {
    [view] + view.subviews.flatMap { descend($0) }
  }
}
