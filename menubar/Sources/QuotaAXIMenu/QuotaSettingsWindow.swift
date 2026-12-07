import AppKit
import QuotaMenuCore
import SwiftUI

// Dimensions and supported destinations from CodexBar Settings/PreferencesView.swift.
enum SettingsPane: Hashable {
  case menuBar, menu, provider(String)

  static let windowWidth: CGFloat = 880
  static let windowHeight: CGFloat = 620
  static let windowMinWidth: CGFloat = 800
  static let windowMinHeight: CGFloat = 540
  static let sidebarWidth: CGFloat = 260
  static let sidebarMinWidth: CGFloat = 200
  static let sidebarMaxWidth: CGFloat = 380
  static let detailMaxWidth: CGFloat = 780

  var title: String {
    switch self {
    case .menuBar: "Menu Bar"
    case .menu: "Menu"
    case .provider(let id): id
    }
  }
}

@MainActor @Observable
final class SettingsReport {
  private(set) var snapshot: QuotaMenuSnapshot
  private var current: SettingsPane
  private var back: [SettingsPane] = []
  private var forward: [SettingsPane] = []
  let marks = ProviderMarks()

  init(_ snapshot: QuotaMenuSnapshot, selected: String?) {
    self.snapshot = snapshot
    current = Self.destination(selected, in: snapshot)
  }

  static func destination(_ id: String?, in snapshot: QuotaMenuSnapshot) -> SettingsPane {
    snapshot.groups.first { $0.id == id }.map { .provider($0.id) } ?? .menuBar
  }

  var pane: SettingsPane {
    get { current }
    set {
      guard newValue != current else { return }
      back.append(current)
      forward.removeAll()
      current = newValue
    }
  }

  var provider: QuotaProviderGroup? {
    guard case .provider(let id) = current else { return nil }
    return snapshot.groups.first { $0.id == id }
  }
  var title: String { provider?.name ?? pane.title }
  var canGoBack: Bool { !back.isEmpty }
  var canGoForward: Bool { !forward.isEmpty }
  func goBack() {
    guard let previous = back.popLast() else { return }
    forward.append(current)
    current = previous
  }
  func goForward() {
    guard let next = forward.popLast() else { return }
    back.append(current)
    current = next
  }

  func update(_ snapshot: QuotaMenuSnapshot) {
    self.snapshot = snapshot
    func missing(_ pane: SettingsPane) -> Bool {
      if case .provider(let id) = pane { return !snapshot.groups.contains { $0.id == id } }
      return false
    }
    back.removeAll { missing($0) }
    forward.removeAll { missing($0) }
    if missing(current) { current = .menuBar }
    while back.last == current { back.removeLast() }
    while forward.last == current { forward.removeLast() }
  }
}

@MainActor
final class QuotaSettingsWindow: NSObject, NSWindowDelegate {
  private var report: SettingsReport?
  private(set) var window: NSWindow?

  func show(settings: QuotaDisplaySettings, snapshot: QuotaMenuSnapshot, selected: String?, percentAllowed: Bool, onRefresh: @escaping () -> Void) {
    if window == nil {
      let report = SettingsReport(snapshot, selected: selected)
      self.report = report
      let root = QuotaPreferencesView(selection: report, settings: settings, percentAllowed: percentAllowed, onRefresh: onRefresh)
      let size = NSSize(width: SettingsPane.windowWidth, height: SettingsPane.windowHeight)
      let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
      window.contentViewController = NSHostingController(rootView: root)
      window.title = report.title
      window.setContentSize(size)
      SettingsWindowToolbar.configure(window)
      SettingsWindowSizing.enforceMinimumSize(window)
      window.isReleasedWhenClosed = false
      window.delegate = self
      window.center()
      self.window = window
    } else {
      report?.update(snapshot)
      report?.pane = SettingsReport.destination(selected, in: snapshot)
    }
    NSApp.activate()
    if let window { SettingsWindowStageBehavior.present(window) }
  }

  func update(_ snapshot: QuotaMenuSnapshot) { report?.update(snapshot) }
  func windowWillClose(_ notification: Notification) {
    window = nil
    report = nil
  }
}
