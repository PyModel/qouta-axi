import Foundation

package struct QuotaReport: Decodable, Sendable {
  package let generatedAt: Date
  package let providers: [QuotaProvider]
  private let schemaVersion: Int

  package static func decode(_ data: Data) throws(QuotaReadError) -> Self {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .custom { decoder in
      let container = try decoder.singleValueContainer()
      let value = try container.decode(String.self)
      if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(value) {
        return date
      }
      if let date = try? Date.ISO8601FormatStyle().parse(value) {
        return date
      }
      throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid quota date.")
    }
    guard let report = try? decoder.decode(Self.self, from: data) else {
      throw QuotaReadError.invalidOutput
    }
    guard report.schemaVersion == 5 || report.schemaVersion == 6 else {
      throw QuotaReadError.unsupportedSchema
    }
    return report
  }

  package var configuredProviders: [QuotaProvider] {
    providers.filter { $0.notSetUp != true }
  }

  package var providerGroups: [QuotaProviderGroup] {
    QuotaProviderGroup.inReportOrder(configuredProviders)
  }

  package func nextReset(after now: Date) -> Date? {
    configuredProviders.lazy.flatMap(\.windows).compactMap(\.resetsAt).filter { $0 > now }.min()
  }
}

package struct QuotaProvider: Decodable, Sendable {
  package let provider: String
  package let windows: [QuotaWindow]
  package let state: QuotaState
  package let credits: QuotaCredits?
  let notSetUp: Bool?
  private let quotaSemantics: Semantics?

  package var name: String {
    switch provider {
    case "claude": "Claude"
    case "codex": "Codex"
    case "cursor": "Cursor"
    case "copilot": "Copilot"
    case "grok": "Grok"
    case "kimi": "Kimi"
    case "zai": "Z.AI"
    case "agy": "Antigravity"
    case "alibaba": "Alibaba"
    case "opencode-go": "OpenCode Go"
    case "commandcode": "Command Code"
    case "minimax": "MiniMax"
    case "mimo": "MiMo"
    case "deepseek": "DeepSeek"
    case "openrouter": "OpenRouter"
    case "elevenlabs": "ElevenLabs"
    case "devin": "Devin"
    case "muse": "Muse"
    case "higgsfield": "Higgsfield"
    default: "Provider"
    }
  }

  package func reading(at now: Date) -> QuotaReading? {
    guard state.canShowReading else { return nil }
    if provider == "agy" {
      // CodexBar's Antigravity mostConstrainedExtraWindow, expressed in remaining
      // units to preserve fractional readings. This names one window, not family
      // or account availability; an explicit window choice bypasses automatic.
      let readings = windows.compactMap { window -> QuotaReading? in
        guard let percent = remainingPercent(in: window, at: now) else { return nil }
        return QuotaReading(percent: percent, scope: window.label, stale: state.isStale)
      }
      let usable = readings.filter { $0.percent > 0 }
      return (usable.isEmpty ? readings : usable).min { $0.percent < $1.percent }
    }
    if let semantics = quotaSemantics {
      // Scoped buckets aren't interchangeable; never choose the larger one.
      let global = semantics.effectiveAvailability.filter {
        $0.scope == "all_models" || $0.scope == "all_products"
      }
      // MiniMax publishes model scopes, not an account-wide allowance. A single
      // known model window can label the badge with its own (scoped) measurement.
      if provider == "minimax", global.isEmpty, windows.count == 1, let window = windows.first,
        semantics.effectiveAvailability.count == 1,
        let model = semantics.effectiveAvailability.first,
        model.status == "known", model.scope.hasPrefix("model:"),
        window.id.hasPrefix(model.scope + ":"),
        model.boundedBy == [window.id], model.effectivePercentRemaining == window.percentRemaining
      {
        return windowReading(id: window.id, at: now)
      }
      guard global.count == 1, let availability = global.first,
        availability.status == "known", !availability.boundedBy.isEmpty,
        availability.boundedBy.allSatisfy({ id in
          windows.contains { $0.id == id && trust($0, at: now) && $0.shareOf == nil }
        }),
        let percent = validPercent(availability.effectivePercentRemaining)
      else { return nil }
      return QuotaReading(percent: percent, scope: nil, stale: state.isStale)
    }
    // A single independent window can be pinned as that window, not as an
    // inferred effective allowance. Stale snapshots may omit all semantics.
    guard windows.count == 1, let window = windows.first else { return nil }
    return windowReading(id: window.id, at: now)
  }

  package func windowReading(id: String, at now: Date) -> QuotaReading? {
    let matches = windows.filter { $0.id == id }
    guard matches.count == 1, let window = matches.first,
      let percent = remainingPercent(in: window, at: now)
    else { return nil }
    return QuotaReading(percent: percent, scope: window.label, stale: state.isStale)
  }

  package func trust(_ window: QuotaWindow, at now: Date) -> Bool {
    state.canShowReading && !(state.untrustedWindowIds ?? []).contains(window.id)
      && !window.hasReset(at: now)
  }

  package func remainingPercent(in window: QuotaWindow, at now: Date) -> Double? {
    guard trust(window, at: now), window.shareOf == nil else { return nil }
    return validPercent(window.percentRemaining)
  }

  private struct Semantics: Decodable, Sendable {
    let effectiveAvailability: [Availability]
  }

  private struct Availability: Decodable, Sendable {
    let scope: String
    let status: String
    let effectivePercentRemaining: Double?
    let boundedBy: [String]
  }
}

package struct QuotaReading: Equatable, Sendable {
  package let percent: Double
  package let scope: String?
  package let stale: Bool

  package var amount: String { formatPercent(percent) }
  package var compact: String { stale ? "~\(amount)" : amount }

  package var description: String {
    let name = scope.map { "\($0): " } ?? ""
    return "\(name)\(amount) remaining\(stale ? ", stale" : "")"
  }
}

package struct QuotaWindow: Decodable, Sendable {
  package let id: String
  package let label: String
  let percentRemaining: Double?
  package let shareOf: String?
  package let percentUsed: Double?
  package let resetsAt: Date?
  package let resetText: String?
  package let remainingCredits: Double?
  package let creditUnit: String?

  package func hasReset(at now: Date) -> Bool {
    resetsAt.map { $0 <= now } ?? false
  }
}

package struct QuotaState: Decodable, Sendable {
  package let status: String
  private let stale: Bool
  package let reason: String?
  let untrustedWindowIds: [String]?

  package var isStale: Bool { stale || status == "stale" }
  package var canShowReading: Bool { status == "fresh" || status == "stale" }

  package var issue: String? {
    if isStale { return "Stale reading" }
    switch (status, reason) {
    case (_, "keychain_access_required"): return "Keychain access needed"
    case (_, "credentials_expired"): return "Credential expired"
    case (_, "usage_not_yet_reported"): return "Usage not yet reported"
    case ("rate_limited", _): return "Rate limited"
    case ("auth_required", _): return "Authentication required"
    case ("fresh", _): return nil
    default: return "Quota unavailable"
    }
  }
}

package struct QuotaCredits: Decodable, Sendable {
  package let unlimited: Bool?
  package let remaining: Double?
  package let unit: String?
  package let balances: [Balance]?

  package struct Balance: Decodable, Sendable {
    package let remaining: Double
    package let unit: String
  }
}

package func quotaPercent(_ number: Double?) -> String? {
  validPercent(number).map(formatPercent)
}

private func validPercent(_ number: Double?) -> Double? {
  guard let number, (0...100).contains(number) else { return nil }
  return number
}

private func formatPercent(_ number: Double) -> String {
  if number > 0 && number < 0.1 { return "<0.1%" }
  if number > 99.9 && number < 100 { return ">99.9%" }
  return number.formatted(.number.precision(.fractionLength(0...1))) + "%"
}
