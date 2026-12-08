import AppKit

@main
enum QuotaAXIMenu {
  @MainActor
  static func main() {
    QuotaScrollStyle.install()
    let app = NSApplication.shared
    let controller = MenuController()
    app.delegate = controller
    app.setActivationPolicy(.accessory)
    app.run()
    withExtendedLifetime(controller) {}
  }
}
