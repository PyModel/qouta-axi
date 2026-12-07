import AppKit
import QuotaMenuCore

@MainActor
final class QuotaStatusMenu: NSObject, NSMenuDelegate {
  let menu = StatusItemMenu(title: "Quota AXI")
  private let marks = ProviderMarks()
  private let navigation = NSMenu(title: "Providers")
  private let refreshItem = NSMenuItem(title: "Refresh", action: nil, keyEquivalent: "r")
  private let settingsItem = NSMenuItem(title: "Settings…", action: nil, keyEquivalent: ",")
  private var switcher: ProviderSwitcherView?
  private var keyMonitor: ProviderSwitcherShortcutEventMonitor?
  private var submenuOpen = false
  private var card: NSMenuItem?
  private var snapshot: QuotaMenuSnapshot?
  private var heightBudget: CGFloat = 0
  // Even at a constrained height, keep one text line below the four-row switcher.
  private let minimumViewport: CGFloat = 18
  private var maximumCardHeight: CGFloat {
    let footer: CGFloat = compactFooter ? 112 : 136
    // In detail, let one more measured metric row fit without stretching short cards.
    let cap: CGFloat = selection == nil ? 224 : 288
    return min(cap, max(minimumViewport, heightBudget - (switcher?.bounds.height ?? 0) - footer))
  }
  // Four switcher rows and a usable viewport don't fit beside a fourth action at 300 pt.
  private var compactFooter: Bool { heightBudget < 330 }
  private let defaults: UserDefaults?
  private static let preferenceKey = "lastQuotaProviderID"
  private var lastProvider: String?
  private var browsingOverview = false
  private var reopenOverview = false
  private(set) var selection: String?
  var onProviderChanged: (() -> Void)?
  var onRefresh: (() -> Void)?
  var onSettings: (() -> Void)?
  var onQuit: (() -> Void)?
  var onOpenSelectedProvider: (() -> Void)?

  init(defaults: UserDefaults? = nil) {
    self.defaults = defaults
    lastProvider = defaults?.string(forKey: Self.preferenceKey)
    super.init()
    menu.handleTrackedKey = { [weak self] event in self?.handleKey(event) == true }
    menu.autoenablesItems = false
    menu.minimumWidth = QuotaPanel.width
    navigation.autoenablesItems = false
    navigation.delegate = self
    let row = PersistentRefreshMenuView(title: "Refresh", systemImageName: nil, shortcutText: "⌘ R")
    { [weak self] in
      self?.refresh()
    }
    row.applySize(width: QuotaPanel.width, height: PersistentRefreshRowMetrics.defaults.rowHeight)
    refreshItem.view = row
    refreshItem.target = self
    refreshItem.action = #selector(refresh)
    let providers = NSMenuItem(title: "Providers", action: nil, keyEquivalent: "")
    providers.submenu = navigation
    menu.addItem(providers)
    menu.addItem(refreshItem)
    settingsItem.target = self
    settingsItem.action = #selector(openSettings)
    menu.addItem(settingsItem)
    let quit = NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q")
    quit.target = self
    menu.addItem(quit)
  }

  func prepare(_ snapshot: QuotaMenuSnapshot, heightBudget: CGFloat) {
    releasePresentation()
    browsingOverview = reopenOverview
    self.snapshot = snapshot
    reconcileSelection()
    menu.appearance = NSApp.effectiveAppearance
    self.heightBudget = heightBudget
    settingsItem.isHidden = compactFooter
    let switcher = makeSwitcher(snapshot)
    self.switcher = switcher
    menu.insertItem(host(switcher), at: 0)
    menu.insertItem(.separator(), at: 1)
    let document = makeDocument(snapshot)
    // On first open reserve space for the pending result; subsequent sessions fit the current card.
    let height =
      snapshot.groups.isEmpty && snapshot.refreshing ? max(180, document.height) : document.height
    let item = host(makeViewport(height: min(maximumCardHeight, height)))
    card = item
    setDocument(document, in: item, resetScroll: true)
    menu.insertItem(item, at: 2)
    menu.insertItem(.separator(), at: 3)
    menuNeedsUpdate(navigation)
    highlight(nil)
    setRefreshEnabled(!snapshot.refreshing)
  }

  func update(_ snapshot: QuotaMenuSnapshot) {
    guard let card, let switcher else { return }
    let previousSelection = selection
    self.snapshot = snapshot
    reconcileSelection()
    setRefreshEnabled(!snapshot.refreshing)
    let document = makeDocument(snapshot)
    if switcher.providerIDs.elementsEqual(snapshot.groups.map(\.id)) {
      switcher.update(snapshot, selection: selection)
      setDocument(document, in: card, resetScroll: previousSelection != selection)
    } else {
      // Spend the existing height on the new grid before adding space. In particular,
      // opening before the first read must not strand the user on an Overview-only tab.
      let allocated = switcher.bounds.height + (card.view?.bounds.height ?? 0)
      let replacement = makeSwitcher(snapshot)
      self.switcher = replacement
      // The first item anchors a tracked status menu. Removing that item can end
      // tracking even if another is inserted at the same index first.
      menu.items[0].view = replacement
      // Preserve space already allocated by AppKit, including on a failure that
      // collapses four rows back to Overview. Normal caps apply only on navigation/open.
      let height = max(minimumViewport, allocated - replacement.bounds.height)
      show(document, height: height, in: card)
    }
  }

  func beginTracking() {
    reopenOverview = false
    endTracking()
    let monitor = ProviderSwitcherShortcutEventMonitor(
      events: [.keyDown, .keyUp],
      peekGate: ProviderSwitcherEventPeekGate(eventTypes: [.keyDown, .keyUp])
    ) { [weak self] event in
      self?.handleKey(event) == true
    }
    keyMonitor = monitor
    monitor.start()
  }

  func endTracking() {
    keyMonitor?.stop()
    keyMonitor = nil
    submenuOpen = false
  }

  func menuWillOpen(_ menu: NSMenu) { if menu === navigation { submenuOpen = true } }
  func menuDidClose(_ menu: NSMenu) { if menu === navigation { submenuOpen = false } }

  private func handleKey(_ event: NSEvent) -> Bool {
    guard event.type == .keyDown, !submenuOpen, let switcher else { return false }
    if StatusItemMenu.isPersistentRefreshShortcut(for: event) {
      refresh()
      return true
    }
    if let index = StatusItemMenu.providerSelectionIndex(for: event) {
      return switcher.handleKeyboardSelection(at: index)
    }
    // Let AppKit use the right arrow to enter the native Providers submenu.
    guard menu.highlightedItem?.submenu == nil,
      let direction = StatusItemMenu.providerNavigationDirection(for: event)
    else { return false }
    return switcher.navigate(direction)
  }

  func releasePresentation() {
    guard card != nil else { return }
    for _ in 0..<4 { menu.removeItem(at: 0) }
    navigation.removeAllItems()
    snapshot = nil
    switcher = nil
    card = nil
    marks.clearCache()
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    guard menu === navigation else { return }
    // Native keyboard/VoiceOver path over the same order as the visible switcher.
    menu.removeAllItems()
    addDestination("Overview", id: nil, to: menu)
    for group in snapshot?.groups ?? [] { addDestination(group.name, id: group.id, to: menu) }
    if compactFooter {
      menu.addItem(.separator())
      let settings = NSMenuItem(
        title: settingsItem.title, action: #selector(openSettings), keyEquivalent: ",")
      settings.target = self
      menu.addItem(settings)
    }
  }

  private func addDestination(_ title: String, id: String?, to menu: NSMenu) {
    let item = NSMenuItem(title: title, action: #selector(chooseDestination(_:)), keyEquivalent: "")
    item.target = self
    if let image = marks.image(for: id)?.copy() as? NSImage {
      image.size = NSSize(width: 16, height: 16)
      item.image = image
    }
    item.representedObject = id
    item.state = id == selection ? .on : .off
    menu.addItem(item)
  }

  private func requestSelection(_ id: String?) {
    // Apply after the current mouse-up transaction (including AppKit's modal menu loop).
    guard let switcher else { return }
    ProviderSwitcherTrackingRunLoopScheduler.schedule { [weak self, weak switcher] in
      guard let self, let switcher, self.switcher === switcher else { return }
      self.select(id)
    }
  }

  func select(_ id: String?) {
    guard let snapshot, let card,
      id == nil || snapshot.groups.contains(where: { $0.id == id })
    else { return }
    let redraw = id != selection
    choose(id)
    guard redraw else { return }
    switcher?.update(snapshot, selection: id)
    let document = makeDocument(snapshot)
    show(document, height: min(document.height, maximumCardHeight), in: card)
  }

  private func show(_ document: PanelColumn, height: CGFloat, in card: NSMenuItem) {
    if card.view?.frame.height == height {
      setDocument(document, in: card, resetScroll: true)
    } else {
      // As in CodexBar, AppKit remeasures a differently sized *item*, not a resized
      // attached custom view. Leave the switcher and footer attached throughout.
      let replacement = host(makeViewport(height: height))
      setDocument(document, in: replacement, resetScroll: true)
      replace(card, with: replacement)
      self.card = replacement
    }
  }

  private func replace(_ item: NSMenuItem, with replacement: NSMenuItem) {
    menu.insertItem(replacement, at: menu.index(of: item))
    menu.removeItem(item)
  }

  private func makeSwitcher(_ snapshot: QuotaMenuSnapshot) -> ProviderSwitcherView {
    let view = ProviderSwitcherView(
      providers: snapshot.groups,
      selected: selection.map(ProviderSwitcherSelection.provider) ?? .overview,
      includesOverview: true, width: QuotaPanel.width, showsIcons: true,
      iconProvider: marks.image(for:),
      weeklyRemainingProvider: { [weak self] id in
        guard let current = self?.snapshot else { return nil }
        return current.groups.first { $0.id == id }?.reading(at: current.timestamp)?.percent
      },
      onSelect: { [weak self] destination in
        self?.requestSelection(destination.instanceID)
      })
    view.update(snapshot, selection: selection)
    return view
  }

  // Overview is a temporary page, never the source of a status-item reading.
  func statusProvider(in groups: [QuotaProviderGroup]) -> QuotaProviderGroup? {
    groups.first { $0.id == lastProvider } ?? groups.first
  }

  private func choose(_ id: String?) {
    selection = id
    browsingOverview = id == nil
    guard let id, id != lastProvider else { return }
    lastProvider = id
    defaults?.set(id, forKey: Self.preferenceKey)
    onProviderChanged?()
  }

  private func reconcileSelection() {
    selection = browsingOverview ? nil : statusProvider(in: snapshot?.groups ?? [])?.id
  }

  private func makeDocument(_ snapshot: QuotaMenuSnapshot, width: CGFloat = QuotaPanel.width)
    -> PanelColumn
  {
    QuotaPanel(snapshot: snapshot, documentWidth: width) { [weak self] id in
      self?.requestSelection(id)
    }
    .document(selection: selection)
  }

  private func makeViewport(height: CGFloat) -> NSScrollView {
    let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: QuotaPanel.width, height: height))
    scroll.drawsBackground = false
    scroll.scrollerStyle = .overlay
    scroll.hasVerticalScroller = true
    scroll.autohidesScrollers = true
    scroll.verticalLineScroll = 26
    return scroll
  }

  private func setDocument(_ document: PanelColumn, in item: NSMenuItem, resetScroll: Bool) {
    guard let scroll = item.view as? NSScrollView else { return }
    let clip = scroll.contentView
    let offset = resetScroll ? 0 : clip.bounds.origin.y
    scroll.documentView = document
    scroll.tile()
    // With “Always show scroll bars”, AppKit subtracts the native scroller width.
    if let snapshot, clip.bounds.width > 0, clip.bounds.width < document.bounds.width {
      scroll.documentView = makeDocument(snapshot, width: clip.bounds.width)
    }
    let lastOffset = max(0, (scroll.documentView?.bounds.height ?? 0) - clip.bounds.height)
    clip.scroll(to: NSPoint(x: 0, y: min(lastOffset, max(0, offset))))
    scroll.reflectScrolledClipView(clip)
  }

  private func host(_ view: NSView) -> NSMenuItem {
    let item = NSMenuItem()
    item.isEnabled = false
    item.view = view
    return item
  }

  @objc private func chooseDestination(_ sender: NSMenuItem) {
    // A standard menu action ends native tracking; immediately present the selected
    // card, so keyboard users don't need to find and reopen the status item themselves.
    let destination = sender.representedObject as? String
    reopenOverview = destination == nil
    choose(destination)
    onOpenSelectedProvider?()
  }

  func highlight(_ item: NSMenuItem?) {
    (refreshItem.view as? PersistentRefreshMenuView)?.setHighlighted(
      item === refreshItem && refreshItem.isEnabled)
  }

  private func setRefreshEnabled(_ enabled: Bool) {
    refreshItem.isEnabled = enabled
    (refreshItem.view as? PersistentRefreshMenuView)?.setEnabled(enabled)
  }

  @objc private func refresh() { if refreshItem.isEnabled { onRefresh?() } }
  @objc private func openSettings() { onSettings?() }
  @objc private func quitApp() { onQuit?() }
}
