import Foundation

enum MoleClientError: LocalizedError, Sendable {
    case cliNotFound
    case executionFailed(Int32, String)

    var errorDescription: String? {
        switch self {
        case .cliNotFound:
            return "Mole CLI not found. Install via: brew install mole"
        case .executionFailed(let code, let msg):
            return msg.isEmpty ? "mo exited with code \(code)" : msg
        }
    }
}

struct MoleClient: Sendable {
    private static let candidatePaths = [
        "/opt/homebrew/bin/mo",
        "/usr/local/bin/mo",
        "/opt/homebrew/bin/mole",
        "/usr/local/bin/mole",
    ]

    private func resolveCLI() throws -> String {
        guard let path = Self.candidatePaths.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
            throw MoleClientError.cliNotFound
        }
        return path
    }

    func fetchStatus() async throws -> MoleStatusSnapshot {
        let cli = try resolveCLI()
        let out = try await run(cli: cli, arguments: ["status", "--json"])
        let data = extractJSONObject(from: out)
        return try JSONDecoder().decode(MoleStatusSnapshot.self, from: data)
    }

    func fetchHistory() async throws -> [MoleHistorySession] {
        let cli = try resolveCLI()
        let out = try await run(cli: cli, arguments: ["history", "--json"])
        let data = extractJSONObject(from: out)
        let resp = try JSONDecoder().decode(MoleHistoryResponse.self, from: data)
        return resp.sessions ?? []
    }

    func scanCleanDryRun(onProgress: @Sendable @escaping (ScanProgress) -> Void) async throws -> CleanScanResult {
        let cli = try resolveCLI()
        let out = try await runStreaming(cli: cli, arguments: ["clean", "--dry-run"], onProgress: onProgress)
        let text = stripANSI(String(data: out, encoding: .utf8) ?? "")
        return Self.parseDryRunOutput(text)
    }

    func runClean() async throws -> [String] {
        let cli = try resolveCLI()
        let out = try await run(cli: cli, arguments: ["clean"])
        let text = stripANSI(String(data: out, encoding: .utf8) ?? "")
        return cleanLines(text)
    }

    func runTool(_ tool: MaintenanceTool, dryRun: Bool) async throws -> [String] {
        let cli = try resolveCLI()
        let args = dryRun ? tool.args + ["--dry-run"] : tool.args
        let out = try await run(cli: cli, arguments: args)
        let text = stripANSI(String(data: out, encoding: .utf8) ?? "")
        return cleanLines(text)
    }

    func analyzeDisk(path: String?) async throws -> DiskAnalysisResult {
        let cli = try resolveCLI()
        var args = ["analyze", "--json"]
        if let path, !path.isEmpty {
            args.append(path)
        }
        let out = try await run(cli: cli, arguments: args)
        let data = extractJSONObject(from: out)
        return Self.parseAnalyzeJSON(data, fallbackRoot: path ?? NSHomeDirectory())
    }

    private func run(cli: String, arguments: [String]) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: cli)
                process.arguments = arguments

                var env = ProcessInfo.processInfo.environment
                env["NO_COLOR"] = "1"
                env["TERM"] = "dumb"
                env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
                process.environment = env

                let stdout = Pipe()
                let stderr = Pipe()
                process.standardOutput = stdout
                process.standardError = stderr

                do {
                    try process.run()
                } catch {
                    continuation.resume(throwing: error)
                    return
                }

                let outData = stdout.fileHandleForReading.readDataToEndOfFile()
                let errData = stderr.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()

                if process.terminationStatus != 0 && outData.isEmpty {
                    let msg = String(data: errData, encoding: .utf8)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    continuation.resume(throwing: MoleClientError.executionFailed(process.terminationStatus, msg))
                    return
                }
                continuation.resume(returning: outData)
            }
        }
    }

    private func runStreaming(
        cli: String,
        arguments: [String],
        onProgress: @Sendable @escaping (ScanProgress) -> Void
    ) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: cli)
                process.arguments = arguments

                var env = ProcessInfo.processInfo.environment
                env["NO_COLOR"] = "1"
                env["TERM"] = "dumb"
                env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
                process.environment = env

                let stdout = Pipe()
                let stderr = Pipe()
                process.standardOutput = stdout
                process.standardError = stderr

                do {
                    try process.run()
                } catch {
                    continuation.resume(throwing: error)
                    return
                }

                let reader = stdout.fileHandleForReading
                var allData = Data()
                var lineBuf = ""
                var progress = ScanProgress()
                var seenCategories = Set<String>()
                onProgress(progress)

                while true {
                    let chunk = reader.availableData
                    if chunk.isEmpty { break }
                    allData.append(chunk)
                    if let str = String(data: chunk, encoding: .utf8) {
                        lineBuf += str
                        while let nl = lineBuf.firstIndex(of: "\n") {
                            let raw = String(lineBuf[..<nl])
                            lineBuf = String(lineBuf[lineBuf.index(after: nl)...])
                            let cleaned = raw
                                .replacingOccurrences(of: #"\u{001B}\[[0-9;]*[A-Za-z]"#, with: "", options: .regularExpression)
                                .trimmingCharacters(in: .whitespacesAndNewlines)
                            if cleaned.hasPrefix("➤") {
                                let cat = cleaned.dropFirst().trimmingCharacters(in: .whitespaces)
                                if !cat.isEmpty {
                                    progress.currentCategory = cat
                                    if seenCategories.insert(cat).inserted {
                                        progress.categoriesSeen = seenCategories.count
                                    }
                                    onProgress(progress)
                                }
                            } else if cleaned.hasPrefix("○") || cleaned.hasPrefix("•") {
                                let body = cleaned.dropFirst().trimmingCharacters(in: .whitespaces)
                                let itemName = body.components(separatedBy: " · ").first ?? body
                                let bytes = ByteFormat.parseHumanSize(body)
                                progress.currentItem = itemName
                                if bytes > 0 {
                                    progress.itemsFound += 1
                                    progress.bytesFound += bytes
                                }
                                onProgress(progress)
                            }
                        }
                    }
                }

                let errData = stderr.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()

                if process.terminationStatus != 0 && allData.isEmpty {
                    let msg = String(data: errData, encoding: .utf8)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    continuation.resume(throwing: MoleClientError.executionFailed(process.terminationStatus, msg))
                    return
                }
                continuation.resume(returning: allData)
            }
        }
    }

    private func extractJSONObject(from data: Data) -> Data {
        if let start = data.firstIndex(of: UInt8(ascii: "{")) {
            return data.subdata(in: start..<data.endIndex)
        }
        return data
    }

    private func stripANSI(_ s: String) -> String {
        s.replacingOccurrences(of: #"\u{001B}\[[0-9;]*[A-Za-z]"#, with: "", options: .regularExpression)
    }

    private func cleanLines(_ text: String) -> [String] {
        text.split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    static func parseDryRunOutput(_ text: String) -> CleanScanResult {
        var currentCategory = "System"
        var bucketItems: [String: [CleanItem]] = [:]
        var order: [String] = []
        var notes: [String] = []
        var counter = 0

        for rawLine in text.split(separator: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.hasPrefix("◎") {
                notes.append(line.dropFirst().trimmingCharacters(in: .whitespaces))
                continue
            }
            if line.hasPrefix("➤") {
                let name = line.dropFirst().trimmingCharacters(in: .whitespaces)
                if !name.isEmpty {
                    currentCategory = name
                    if !order.contains(name) { order.append(name) }
                }
                continue
            }
            if line.hasPrefix("○") || line.hasPrefix("•") {
                let body = line.dropFirst().trimmingCharacters(in: .whitespaces)
                let cleanedBody = body.replacingOccurrences(of: " dry", with: "")
                let parts = cleanedBody.components(separatedBy: " · ")
                let name = parts.first?.trimmingCharacters(in: .whitespaces) ?? cleanedBody
                let detail = parts.count > 1 ? parts.dropFirst().joined(separator: " · ") : ""
                let bytes = ByteFormat.parseHumanSize(cleanedBody)

                if bytes > 0 || cleanedBody.localizedCaseInsensitiveContains("would") {
                    counter += 1
                    if !order.contains(currentCategory) { order.append(currentCategory) }
                    let item = CleanItem(
                        id: "\(currentCategory)-\(counter)",
                        name: name,
                        detail: detail,
                        bytes: bytes
                    )
                    bucketItems[currentCategory, default: []].append(item)
                }
            }
        }

        let categories: [CleanCategory] = order.compactMap { name in
            let items = (bucketItems[name] ?? []).sorted { $0.bytes > $1.bytes }
            guard !items.isEmpty else { return nil }
            let total = items.reduce(0) { $0 + $1.bytes }
            return CleanCategory(id: name.lowercased(), name: name, items: items, bytes: total)
        }.sorted { $0.bytes > $1.bytes }

        let totalBytes = categories.reduce(0) { $0 + $1.bytes }
        let totalEntries = categories.reduce(0) { $0 + $1.items.count }

        return CleanScanResult(
            categories: categories,
            totalBytes: totalBytes,
            totalEntries: totalEntries,
            scannedAt: Date(),
            notes: notes
        )
    }

    static func parseAnalyzeJSON(_ data: Data, fallbackRoot: String) -> DiskAnalysisResult {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return DiskAnalysisResult(rootPath: fallbackRoot, totalBytes: 0, entries: [])
        }

        let root = (obj["path"] as? String) ?? fallbackRoot
        let total = (obj["total_size"] as? NSNumber)?.uint64Value
            ?? (obj["size"] as? NSNumber)?.uint64Value
            ?? 0

        let rawEntries = (obj["entries"] as? [[String: Any]])
            ?? (obj["children"] as? [[String: Any]])
            ?? (obj["items"] as? [[String: Any]])
            ?? []

        let entries: [DiskEntry] = rawEntries.compactMap { dict in
            let path = (dict["path"] as? String) ?? ""
            let name = (dict["name"] as? String)
                ?? (path.isEmpty ? nil : (path as NSString).lastPathComponent)
            guard let name, !name.isEmpty else { return nil }
            let size = (dict["size"] as? NSNumber)?.uint64Value
                ?? (dict["bytes"] as? NSNumber)?.uint64Value
                ?? 0
            let isDir = (dict["is_dir"] as? Bool) ?? (dict["type"] as? String == "dir")
            let fullPath = path.isEmpty ? (root as NSString).appendingPathComponent(name) : path
            return DiskEntry(id: fullPath, name: name, path: fullPath, bytes: size, isDir: isDir)
        }.sorted { $0.bytes > $1.bytes }

        let computedTotal = total > 0 ? total : entries.reduce(0) { $0 + $1.bytes }
        return DiskAnalysisResult(rootPath: root, totalBytes: computedTotal, entries: entries)
    }
}
