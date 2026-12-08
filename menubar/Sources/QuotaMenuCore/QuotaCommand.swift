import Darwin
import Foundation

package enum QuotaReadError: Error, Equatable, Sendable {
  case cliNotFound, launchFailed, timedOut, outputTooLarge, invalidOutput, unsupportedSchema,
    cliFailed, cancelled

  package var message: String {
    switch self {
    case .cliNotFound: "quota-axi was not found. Install the CLI, then refresh."
    case .launchFailed: "Could not launch quota-axi."
    case .timedOut: "quota-axi did not respond in time."
    case .outputTooLarge: "The quota report exceeded the size limit."
    case .invalidOutput: "quota-axi did not return a readable quota report."
    case .unsupportedSchema: "This version of the quota report is not supported."
    case .cliFailed: "quota-axi could not complete the read."
    case .cancelled: "Quota refresh cancelled."
    }
  }
}

package struct QuotaCommand: Sendable {
  package let executable: URL
  package let arguments: [String]
  package let environment: [String: String]

  package init(executable: URL, arguments: [String], environment: [String: String]) {
    self.executable = executable
    self.arguments = arguments
    self.environment = environment
  }

  package static func resolve(
    environment: [String: String], home: URL, providers: [String]
  ) throws(QuotaReadError) -> Self {
    let fm = FileManager.default
    let standardPath = [
      "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin",
      home.appending(path: ".local/bin").path,
    ]
    let inheritedPath = (environment["PATH"] ?? "").split(separator: ":")
      .map(String.init).filter { $0.hasPrefix("/") }
    let cli: URL
    if let override = environment["QUOTA_AXI_CLI"], !override.isEmpty {
      guard override.hasPrefix("/"), isExecutable(override, with: fm) else {
        throw .cliNotFound
      }
      cli = URL(fileURLWithPath: override)
    } else {
      let nvm =
        environment["NVM_DIR"].flatMap { $0.hasPrefix("/") ? URL(fileURLWithPath: $0) : nil }
        ?? home.appending(path: ".nvm")
      let sources = inheritedPath + nvmPaths(in: nvm, with: fm) + standardPath
      guard let directory = sources.first(where: { isExecutable($0 + "/quota-axi", with: fm) })
      else {
        throw .cliNotFound
      }
      cli = URL(fileURLWithPath: directory + "/quota-axi")
    }

    var childEnv = environment
    // The npm launcher uses /usr/bin/env node. Prepend the directory that
    // owns the selected launcher, and keep standard paths available to its
    // provider subprocesses (for example, agy in ~/.local/bin).
    var seen = Set<String>()
    childEnv["PATH"] = ([cli.deletingLastPathComponent().path] + inheritedPath + standardPath)
      .filter { seen.insert($0).inserted }.joined(separator: ":")
    var arguments = ["--json", "--no-credential-refresh"]
    if !providers.isEmpty { arguments += ["--provider", providers.joined(separator: ",")] }
    return Self(executable: cli, arguments: arguments, environment: childEnv)
  }

  private static func isExecutable(_ path: String, with fm: FileManager) -> Bool {
    var directory: ObjCBool = false
    return fm.fileExists(atPath: path, isDirectory: &directory) && !directory.boolValue
      && fm.isExecutableFile(atPath: path)
  }

  private static func nvmPaths(in root: URL, with fm: FileManager) -> [String] {
    let folder = root.appending(path: "versions/node")
    guard let versions = try? fm.contentsOfDirectory(atPath: folder.path) else { return [] }
    return
      versions
      .filter { $0.range(of: #"^v[0-9]+\.[0-9]+\.[0-9]+$"#, options: .regularExpression) != nil }
      .sorted { $0.compare($1, options: .numeric) == .orderedDescending }
      .map { folder.appending(path: $0).appending(path: "bin").path }
      .filter { isExecutable($0 + "/node", with: fm) }
  }

  @concurrent
  package static func readQuota(
    environment: [String: String], home: URL, providers: [String]
  ) async throws(QuotaReadError) -> QuotaReport {
    guard !Task.isCancelled else { throw .cancelled }
    let command = try resolve(environment: environment, home: home, providers: providers)
    return try QuotaReport.decode(command.output())
  }

  // Foundation's blocking reads can wait indefinitely if another process
  // inherits the pipe writer. Drain partial reads bounded by a monotonic
  // deadline; after exit, a quiet pipe is done even without EOF.
  package func output(
    timeout: Duration = .seconds(45), maxBytes: Int = 2_097_152
  ) throws(QuotaReadError) -> Data {
    let task = Process()
    let pipe = Pipe()
    let reader = pipe.fileHandleForReading
    let fd = reader.fileDescriptor
    guard fcntl(fd, F_SETFL, O_NONBLOCK) != -1 else { throw .launchFailed }
    defer { try? reader.close() }

    task.executableURL = executable
    task.arguments = arguments
    task.environment = environment
    task.standardInput = FileHandle.nullDevice
    task.standardOutput = pipe
    task.standardError = FileHandle.nullDevice
    do { try task.run() } catch { throw .launchFailed }

    let deadline = ContinuousClock.now.advanced(by: timeout)
    var data = Data()
    var buffer = [UInt8](repeating: 0, count: 16_384)
    var reachedEOF = false
    while ContinuousClock.now < deadline && !Task.isCancelled {
      if reachedEOF {
        if !task.isRunning { break }
        _ = poll(nil, 0, 25)
        continue
      }
      let exited = !task.isRunning
      var event = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
      let ready = poll(&event, 1, exited ? 0 : 25)
      if ready == 0 {
        if exited { break }
        continue
      }
      if ready == -1 {
        if errno == EINTR { continue }
        if task.isRunning { task.terminate() }
        throw .invalidOutput
      }
      let size = buffer.withUnsafeMutableBytes { read(fd, $0.baseAddress, $0.count) }
      if size == 0 {
        reachedEOF = true
      } else if size < 0 {
        if errno == EINTR { continue }
        if errno == EAGAIN || errno == EWOULDBLOCK {
          if exited { break }
          continue
        }
        if task.isRunning { task.terminate() }
        throw .invalidOutput
      } else {
        guard size <= maxBytes - data.count else {
          if task.isRunning { task.terminate() }
          throw .outputTooLarge
        }
        data.append(contentsOf: buffer.prefix(size))
      }
    }
    if task.isRunning {
      task.terminate()
      throw Task.isCancelled ? .cancelled : .timedOut
    }
    guard task.terminationReason == .exit, [0, 1].contains(task.terminationStatus) else {
      throw .cliFailed
    }
    return data
  }
}
