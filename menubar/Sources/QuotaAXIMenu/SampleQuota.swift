import Foundation
import QuotaMenuCore

enum SampleQuota {
  static func report(at now: Date) throws -> QuotaReport {
    let stamp = now.ISO8601Format()
    let session = now.addingTimeInterval(6_120).ISO8601Format()
    let weekly = now.addingTimeInterval(280_800).ISO8601Format()
    let cycle = now.addingTimeInterval(777_600).ISO8601Format()
    let snapshot = """
      {
        "schemaVersion": 5, "generatedAt": "\(stamp)", "providers": [
          {
            "provider": "claude", "state": {"status": "fresh", "stale": false},
            "windows": [
              {"id": "five_hour", "label": "5-hour", "percentRemaining": 82, "resetsAt": "\(session)"},
              {"id": "seven_day", "label": "Weekly", "percentRemaining": 64, "resetsAt": "\(weekly)"}
            ],
            "quotaSemantics": {"effectiveAvailability": [
              {"scope": "all_models", "status": "known", "effectivePercentRemaining": 64,
               "boundedBy": ["five_hour", "seven_day"]}
            ]}
          },
          {
            "provider": "codex", "state": {"status": "fresh", "stale": false},
            "windows": [
              {"id": "five_hour", "label": "5-hour", "percentRemaining": 47, "resetsAt": "\(session)"},
              {"id": "weekly", "label": "Weekly", "percentRemaining": 73, "resetsAt": "\(weekly)"}
            ],
            "quotaSemantics": {"effectiveAvailability": [
              {"scope": "all_models", "status": "known", "effectivePercentRemaining": 47,
               "boundedBy": ["five_hour", "weekly"]}
            ]}
          },
          {
            "provider": "cursor", "state": {"status": "stale", "stale": true},
            "windows": [{"id": "cycle", "label": "Billing cycle", "percentRemaining": 26, "resetsAt": "\(cycle)"}]
          },
          {
            "provider": "minimax", "state": {"status": "fresh", "stale": false},
            "windows": [{"id": "prompts", "label": "Prompts", "percentRemaining": 98, "resetsAt": "\(weekly)"}]
          },
          {"provider": "copilot", "state": {"status": "auth_required", "stale": false}, "windows": []}
        ]
      }
      """
    return try QuotaReport.decode(Data(snapshot.utf8))
  }
}
