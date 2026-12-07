import AppKit

@MainActor
final class ProviderMarks {
  private let directory: URL?
  private var templates: [String: NSImage] = [:]

  init() {
    let bundle =
      if Bundle.main.bundleURL.pathExtension == "app" {
        Bundle.main.url(forResource: "QuotaAXIMenu_QuotaAXIMenu", withExtension: "bundle")
          .flatMap { Bundle(url: $0) }
      } else {
        Optional(Bundle.module)
      }
    directory = bundle?.resourceURL?.appendingPathComponent("ProviderMarks", isDirectory: true)
  }

  func image(for id: String?) -> NSImage? {
    guard let id else { return symbol("square.grid.2x2") }
    return template(for: id) ?? symbol("circle.dashed")
  }

  func template(for id: String) -> NSImage? {
    if let cached = templates[id] { return cached }
    guard let directory, !id.isEmpty, id.utf8.allSatisfy({ (97...122).contains($0) || $0 == 45 }),
      let image = NSImage(contentsOf: directory.appendingPathComponent("\(id).svg")), image.isValid
    else { return nil }
    image.isTemplate = true
    templates[id] = image
    return image
  }

  func clearCache() { templates.removeAll() }

  private func symbol(_ name: String) -> NSImage? {
    NSImage(systemSymbolName: name, accessibilityDescription: nil)
  }
}
