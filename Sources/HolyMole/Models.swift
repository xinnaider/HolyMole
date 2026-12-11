import Foundation

enum SidebarSection: String, CaseIterable, Identifiable, Sendable {
    case health = "Health"
    case clean = "Smart Clean"
    case disk = "Disk Map"
    case tools = "Tools"
    case history = "History"
    case settings = "Settings"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .health: return "gauge.with.dots.needle.33percent"
        case .clean: return "sparkles"
        case .disk: return "internaldrive"
        case .tools: return "wrench.and.screwdriver"
        case .history: return "clock.arrow.circlepath"
        case .settings: return "slider.horizontal.3"
        }
    }
}

enum MenuBarMode: String, CaseIterable, Sendable {
    case icon = "Icon"
    case metrics = "Metrics"
}

enum MaintenanceTool: String, CaseIterable, Identifiable, Sendable {
    case optimize
    case purge
    case installer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .optimize: return "Optimize"
        case .purge: return "Purge"
        case .installer: return "Installers"
        }
    }

    var subtitle: String {
        switch self {
        case .optimize: return "Refresh system caches, Spotlight & DNS services"
        case .purge: return "Remove stale node_modules, .build, target & venv artifacts"
        case .installer: return "Find & remove leftover .dmg, .pkg and .zip installers"
        }
    }

    var args: [String] { [rawValue] }
}

// MARK: - Mole `mo status --json`

struct MoleStatusSnapshot: Decodable, Sendable {
    let healthScore: Int
    let cpu: MoleCPU
    let memory: MoleMemory
    let disks: [MoleDisk]
    let batteries: [MoleBattery]?
    let thermal: MoleThermal?
    let topProcesses: [MoleProcess]?

    enum CodingKeys: String, CodingKey {
        case healthScore = "health_score"
        case topProcesses = "top_processes"
        case cpu, memory, disks, batteries, thermal
    }
    var primaryDisk: MoleDisk? {
        disks.first(where: { $0.mount == "/" }) ?? disks.first
    }

    var primaryBattery: MoleBattery? {
        batteries?.first
    }
}

struct MoleCPU: Decodable, Sendable {
    let usage: Double
    let logicalCPU: Int?

    enum CodingKeys: String, CodingKey {
        case usage
        case logicalCPU = "logical_cpu"
    }
}

struct MoleMemory: Decodable, Sendable {
    let used: UInt64
    let total: UInt64
    let available: UInt64?
    let usedPercent: Double
    let swapUsed: UInt64?
    let swapTotal: UInt64?
    let cached: UInt64?
    let pressure: String?

    enum CodingKeys: String, CodingKey {
        case used, total, available, cached, pressure
        case usedPercent = "used_percent"
        case swapUsed = "swap_used"
        case swapTotal = "swap_total"
    }
}

struct MoleDisk: Decodable, Sendable {
    let mount: String
    let used: UInt64
    let total: UInt64
    let usedPercent: Double
    let smartStatus: String?

    enum CodingKeys: String, CodingKey {
        case mount, used, total
        case usedPercent = "used_percent"
        case smartStatus = "smart_status"
    }

    var freeBytes: UInt64 {
        total > used ? total - used : 0
    }
}

struct MoleBattery: Decodable, Sendable {
    let percent: Double
    let status: String?
    let health: String?
    let cycleCount: Int?
    let capacity: Int?

    enum CodingKeys: String, CodingKey {
        case percent, status, health, capacity
        case cycleCount = "cycle_count"
    }
}

struct MoleThermal: Decodable, Sendable {
    let batteryTemp: Double?
    let systemPower: Double?
    let adapterPower: Double?

    enum CodingKeys: String, CodingKey {
        case batteryTemp = "battery_temp"
        case systemPower = "system_power"
        case adapterPower = "adapter_power"
    }
}

struct MoleProcess: Decodable, Identifiable, Hashable, Sendable {
    let pid: Int
    let name: String
    let cpu: Double
    let memory: Double
    let memoryBytes: UInt64?

    var id: Int { pid }

    enum CodingKeys: String, CodingKey {
        case pid, name, cpu, memory
        case memoryBytes = "memory_bytes"
    }
}

struct ScanProgress: Equatable, Sendable {
    var currentCategory: String = "Starting…"
    var currentItem: String = ""
    var categoriesSeen: Int = 0
    var itemsFound: Int = 0
    var bytesFound: UInt64 = 0

    var fraction: Double {
        let stageFrac = Double(categoriesSeen) / 7.5
        let itemBoost = min(0.12, Double(itemsFound) * 0.0025)
        return min(0.95, max(0.06, stageFrac + itemBoost))
    }

    var percent: Int {
        Int((fraction * 100).rounded())
    }
}

// MARK: - Smart Clean Dry-run Detailed Model

struct CleanItem: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let detail: String
    let bytes: UInt64

    var formattedSize: String {
        bytes > 0 ? ByteFormat.compact(bytes) : "—"
    }
}

struct CleanCategory: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let items: [CleanItem]
    let bytes: UInt64

    var formattedSize: String {
        ByteFormat.compact(bytes)
    }
}

struct CleanScanResult: Sendable {
    let categories: [CleanCategory]
    let totalBytes: UInt64
    let totalEntries: Int
    let scannedAt: Date
    let notes: [String]

    var formattedTotal: String {
        ByteFormat.compact(totalBytes)
    }
}

// MARK: - Disk Map (`mo analyze --json`)

struct DiskEntry: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let path: String
    let bytes: UInt64
    let isDir: Bool

    var formattedSize: String {
        ByteFormat.compact(bytes)
    }
}

struct DiskAnalysisResult: Sendable {
    let rootPath: String
    let totalBytes: UInt64
    let entries: [DiskEntry]
}

// MARK: - Mole `mo history --json`

struct MoleHistoryResponse: Decodable, Sendable {
    let sessions: [MoleHistorySession]?
}

struct MoleHistorySession: Decodable, Identifiable, Hashable, Sendable {
    let command: String
    let runID: String
    let startedAt: String
    let items: Int?
    let size: String?
    let operationCount: Int?

    var id: String { runID }

    enum CodingKeys: String, CodingKey {
        case command, items, size
        case runID = "run_id"
        case startedAt = "started_at"
        case operationCount = "operation_count"
    }
}

// MARK: - Formatting

enum ByteFormat {
    static func compact(_ bytes: UInt64) -> String {
        let gb = Double(bytes) / 1_000_000_000
        if gb >= 1.0 {
            return String(format: "%.2f GB", gb)
        }
        let mb = Double(bytes) / 1_000_000
        if mb >= 1.0 {
            return String(format: "%.1f MB", mb)
        }
        let kb = Double(bytes) / 1_000
        if kb >= 1.0 {
            return String(format: "%.0f KB", kb)
        }
        return "\(bytes) B"
    }

    static func gib(_ bytes: UInt64) -> String {
        let g = Double(bytes) / 1_073_741_824
        return String(format: "%.1f GB", g)
    }

    static func parseHumanSize(_ raw: String) -> UInt64 {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let pattern = #"([0-9]+(?:\.[0-9]+)?)\s*(TB|GB|MB|KB|B)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned)),
              let rVal = Range(match.range(at: 1), in: cleaned),
              let rUnit = Range(match.range(at: 2), in: cleaned),
              let val = Double(cleaned[rVal])
        else { return 0 }

        switch String(cleaned[rUnit]) {
        case "TB": return UInt64(val * 1_000_000_000_000)
        case "GB": return UInt64(val * 1_000_000_000)
        case "MB": return UInt64(val * 1_000_000)
        case "KB": return UInt64(val * 1_000)
        default: return UInt64(val)
        }
    }
}
