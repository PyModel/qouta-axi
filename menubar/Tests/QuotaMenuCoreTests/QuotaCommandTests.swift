import Foundation
import QuotaMenuCore
import XCTest

final class QuotaCommandTests: XCTestCase {
  func testFinderPathDiscoversNvmLauncherAndRunsItsPairedNode() throws {
    let home = try temporaryDirectory()
    defer { try? FileManager.default.removeItem(at: home) }
    let bin = home.appending(path: ".nvm/versions/node/v24.22.2/bin")
    try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
    try executable("#!/bin/sh\nprintf '%s\\n' paired-node \"$@\"\n", in: bin, name: "node")
    try executable("#!/usr/bin/env node\n", in: bin, name: "quota-axi")

    let command = try QuotaCommand.resolve(
      environment: ["PATH": "/usr/bin:/bin"], home: home, providers: ["claude", "codex"])
    XCTAssertEqual(command.executable.path, bin.appending(path: "quota-axi").path)
    let output = try command.output()
    let lines = String(decoding: output, as: UTF8.self).split(separator: "\n").map(String.init)
    XCTAssertEqual(
      Array(lines.dropFirst(2)),
      ["--json", "--no-credential-refresh", "--provider", "claude,codex"])
    XCTAssertEqual(lines.first, "paired-node")
  }

  func testInvalidExplicitPathFailsClosed() throws {
    let home = try temporaryDirectory()
    defer { try? FileManager.default.removeItem(at: home) }
    XCTAssertThrowsError(
      try QuotaCommand.resolve(
        environment: ["QUOTA_AXI_CLI": "quota-axi"], home: home, providers: [])
    ) {
      XCTAssertEqual($0 as? QuotaReadError, .cliNotFound)
    }
  }

  func testExitOneStillCarriesAReportAndNonReportExitDoesNot() throws {
    let report = try command("/bin/sh", ["-c", "printf report; exit 1"]).output()
    XCTAssertEqual(String(decoding: report, as: UTF8.self), "report")
    XCTAssertThrowsError(try command("/bin/sh", ["-c", "printf report; exit 2"]).output()) {
      XCTAssertEqual($0 as? QuotaReadError, .cliFailed)
    }
  }

  func testOutputCapStopsAnUnboundedWriter() {
    XCTAssertThrowsError(
      try command("/usr/bin/yes", []).output(timeout: .seconds(2), maxBytes: 32_768)
    ) {
      XCTAssertEqual($0 as? QuotaReadError, .outputTooLarge)
    }
  }

  func testTimeoutIsNotAnEmptySuccessfulReading() {
    XCTAssertThrowsError(try command("/bin/sleep", ["3"]).output(timeout: .milliseconds(60))) {
      XCTAssertEqual($0 as? QuotaReadError, .timedOut)
    }
  }

  func testAnInheritedPipeWriterDoesNotHideTheExitedClientsOutput() throws {
    let output = try command("/bin/sh", ["-c", "sleep 2 & printf report"]).output(
      timeout: .seconds(1))
    XCTAssertEqual(String(decoding: output, as: UTF8.self), "report")
  }

  private func command(_ path: String, _ args: [String]) -> QuotaCommand {
    QuotaCommand(
      executable: URL(fileURLWithPath: path), arguments: args,
      environment: ["PATH": "/usr/bin:/bin"])
  }

  private func temporaryDirectory() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
    return url
  }

  private func executable(_ contents: String, in directory: URL, name: String) throws {
    let file = directory.appending(path: name)
    try Data(contents.utf8).write(to: file)
    try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: file.path)
  }
}
