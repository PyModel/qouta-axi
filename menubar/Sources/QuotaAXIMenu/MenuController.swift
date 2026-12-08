import AppKit
import QuotaMenuCore

@MainActor
final class MenuController: NSObject, NSApplicationDelegate, NSMenuDelegate {
  private enum Reading {
    case waiting
    case report(QuotaReport)
    case failed(QuotaReadError)
  }

  private let sampleMode = CommandLine.arguments.contains("--sample-data")
  private let environment = ProcessInfo.processInfo.environment
  private var statusItem: NSStatusItem?
  private var reading = Reading.waiting
  private var refreshTask: Task<Void, Never>?
  private var refreshTimer: Timer?
  private var resetTimer: Timer?
  private lazy var statusMenu = QuotaStatusMenu(defaults: sampleMode ? nil : .standard)
  private let badge = QuotaStatusBadge()
  private lazy var display = QuotaDisplaySettings(defaults: sampleMode ? nil : .standard)
  private let settingsPanel = QuotaSettingsWindow()
  private var percentAllowed: Bool { environment["QUOTA_AXI_MENU_PINS"] != "" }
  private var menuIsOpen = false
  private var quitting = false

  private var report: QuotaReport? {
    if case .report(let value) = reading { return value }
    return nil
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    statusItem = item
    statusMenu.onProviderChanged = { [weak self] in
      guard let self else { return }
      self.updateStatusItem()
      if self.settingsPanel.window != nil { self.settingsPanel.update(self.menuSnapshot(forSettings: true)) }
    }
    statusMenu.menu.delegate = self
    statusMenu.onRefresh = { [weak self] in self?.refresh() }
    display.onChange = { [weak self] in self?.updatePresentation() }
    statusMenu.onSettings = { [weak self] in self?.showSettings() }
    statusMenu.onQuit = { NSApp.terminate(nil) }
    statusMenu.onOpenSelectedProvider = { [weak self] in
      DispatchQueue.main.async {
        guard let self, !self.menuIsOpen, !self.quitting else { return }
        self.statusItem?.button?.performClick(nil)
      }
    }
    item.menu = statusMenu.menu
    refresh()

    if !sampleMode {
      let timer = Timer(
        timeInterval: 300, target: self,
        selector: #selector(refresh), userInfo: nil, repeats: true)
      timer.tolerance = 15
      RunLoop.main.add(timer, forMode: .common)
      refreshTimer = timer
    }
  }

  func applicationOpenUntitledFile(_ sender: NSApplication) -> Bool {
    showSettings()
    return true
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    showSettings()
    return false // We handled the reopen; don't ask AppKit to open another window.
  }

  private func showSettings() {
    guard !quitting else { return }
    settingsPanel.show(
      settings: display, snapshot: menuSnapshot(forSettings: true),
      percentAllowed: percentAllowed, onRefresh: { [weak self] in self?.refresh() })
  }

  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    refreshTimer?.invalidate()
    resetTimer?.invalidate()
    guard let refreshTask else { return .terminateNow }
    quitting = true
    refreshTask.cancel()
    return .terminateLater
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    guard menu === statusMenu.menu, !menuIsOpen else { return }
    let availableHeight = statusItem?.button?.window?.screen?.visibleFrame.height ?? 560
    statusMenu.prepare(menuSnapshot(), heightBudget: availableHeight - 16)
  }

  func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
    if menu === statusMenu.menu { statusMenu.highlight(item) }
  }

  func menuWillOpen(_ menu: NSMenu) {
    if menu === statusMenu.menu {
      menuIsOpen = true
      statusMenu.beginTracking()
      scheduleResetUpdate()
    }
  }

  func menuDidClose(_ menu: NSMenu) {
    guard menu === statusMenu.menu else { return }
    statusMenu.endTracking()
    menuIsOpen = false
    scheduleResetUpdate()
    // Let AppKit dispatch any final menu action before dropping its items.
    DispatchQueue.main.async { [weak self] in
      guard let self, !self.menuIsOpen else { return }
      self.statusMenu.releasePresentation()
      self.updateStatusItem()
    }
  }

  @objc private func refresh() {
    guard refreshTask == nil, !quitting else { return }
    let env = environment
    let home = FileManager.default.homeDirectoryForCurrentUser
    let providers = ids(in: env["QUOTA_AXI_MENU_PROVIDERS"] ?? "")
    let sample = sampleMode

    refreshTask = Task { [weak self] in
      let result: Reading
      do {
        if sample {
          result = .report(try SampleQuota.report(at: .now))
        } else {
          result = .report(
            try await QuotaCommand.readQuota(
              environment: env, home: home, providers: providers))
        }
      } catch let error as QuotaReadError {
        result = .failed(error)
      } catch {
        result = .failed(.invalidOutput)
      }
      self?.finish(result)
    }
    updatePresentation()
  }

  private func finish(_ result: Reading) {
    refreshTask = nil
    if quitting {
      NSApp.reply(toApplicationShouldTerminate: true)
      return
    }
    // Never assume an earlier snapshot belongs to the current CLI account.
    reading = result
    updatePresentation()
    scheduleResetUpdate()
  }

  private func scheduleResetUpdate() {
    resetTimer?.invalidate()
    resetTimer = nil
    let now = Date.now
    guard let report else { return }
    // Only the visible card needs its relative subtitle advanced between CLI reads.
    let age = now.timeIntervalSince(report.generatedAt)
    let nextMinute = (floor(max(0, age) / 60) + 1) * 60
    let subtitleChange =
      menuIsOpen && age < 86_400
      ? report.generatedAt.addingTimeInterval(nextMinute) : nil
    let next = [subtitleChange, report.nextReset(after: now)]
      .compactMap { $0 }.filter { $0 > now }.min()
    guard let next else { return }
    let timer = Timer(
      fireAt: next, interval: 0, target: self,
      selector: #selector(resetReached), userInfo: nil, repeats: false)
    RunLoop.main.add(timer, forMode: .common)
    resetTimer = timer
  }

  @objc private func resetReached() {
    updatePresentation()
    scheduleResetUpdate()
  }

  private func updatePresentation() {
    if menuIsOpen { statusMenu.update(menuSnapshot()) }
    if settingsPanel.window != nil { settingsPanel.update(menuSnapshot(forSettings: true)) }
    updateStatusItem()
  }

  private func badgeProvider(in reported: [QuotaProviderGroup]) -> QuotaProviderGroup? {
    statusMenu.statusProvider(in: display.options.groups(for: reported))
  }

  private var readActivity: QuotaReadActivity {
    guard !sampleMode else { return .idle }
    if case .waiting = reading { return .loading }
    guard refreshTask != nil else { return .idle }
    return report == nil ? .loading : .refreshing
  }

  private func updateStatusItem() {
    guard let item = statusItem else { return }
    let provider = badgeProvider(in: report?.providerGroups ?? [])
    badge.apply(
      provider, to: item, showUsage: percentAllowed && display.options.showPercent,
      status: (sampleMode ? "Sample data · " : "") + statusText, activity: readActivity,
      at: .now)
  }

  private var statusText: String {
    switch readActivity {
    case .loading: return QuotaLoadingLabel.title
    case .refreshing: return "Refreshing · previous report"
    case .idle: break
    }
    switch reading {
    case .waiting: return "Waiting for first read"
    case .failed: return "No current report"
    case .report(let report):
      return MenuUpdatedTime.updatedString(from: report.generatedAt)
    }
  }

  private func menuSnapshot(forSettings: Bool = false) -> QuotaMenuSnapshot {
    let reported = report?.providerGroups ?? []
    let groups = forSettings ? reported : display.options.groups(for: reported)
    let message: String?
    switch reading {
    case .waiting: message = nil
    case .failed(let error): message = error.message
    case .report:
      message =
        groups.isEmpty
        ? (reported.isEmpty
          ? "No configured providers" : "All providers hidden. Open Settings to show a provider.")
        : nil
    }
    return QuotaMenuSnapshot(
      groups: groups, status: (sampleMode ? "Sample data · " : "") + statusText,
      message: message, timestamp: .now, activity: readActivity, display: display.options,
      badgeProviderID: forSettings ? badgeProvider(in: reported)?.id : nil)
  }

  private func ids(in value: String) -> [String] {
    var seen = Set<String>()
    return value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
      .filter { !$0.isEmpty && seen.insert($0).inserted }
  }
}
