import AppKit
import Foundation
import Observation

struct ActivityNotice: Identifiable, Equatable, Sendable {
    let id = UUID()
    let section: SidebarSection
    let title: String
    let detail: String
}

@MainActor
@Observable
final class HolyMoleStore {
    var selectedSection: SidebarSection = .health {
        didSet {
            if completedNotice?.section == selectedSection {
                completedNotice = nil
            }
        }
    }

    var status: MoleStatusSnapshot?
    var cpuHistory: [Double] = []
    var memoryHistory: [Double] = []
    var scanResult: CleanScanResult?
    var diskAnalysis: DiskAnalysisResult?
    var history: [MoleHistorySession] = []

    var expandedCategoryIDs: Set<String> = []
    var cleanFilter: String = ""
    var confirmClean = false

    var isRefreshingStatus = false
    var isScanning = false
    var isCleaning = false
    var isAnalyzingDisk = false
    var runningTool: MaintenanceTool?

    /// Clickable completion notice shown in the sidebar when a background task finishes.
    var completedNotice: ActivityNotice?
    var scanProgress = ScanProgress()

    var cleanOutputLines: [String] = []
    var toolOutputs: [MaintenanceTool: [String]] = [:]
    var errorMessage: String?

    // Permissions & Onboarding
    var hasMoleCLI = false
    var hasFullDiskAccess = false
    var showOnboarding: Bool

    var showMenuBarIcon: Bool {
        didSet {
            UserDefaults.standard.set(showMenuBarIcon, forKey: Self.menuBarKey)
        }
    }

    var menuBarMode: MenuBarMode {
        didSet {
            UserDefaults.standard.set(menuBarMode.rawValue, forKey: Self.menuBarModeKey)
        }
    }

    var refreshIntervalSeconds: Int {
        didSet {
            UserDefaults.standard.set(refreshIntervalSeconds, forKey: Self.intervalKey)
            restartPolling()
        }
    }

    var activeTaskSummary: (section: SidebarSection, label: String)? {
        if isCleaning { return (.clean, "Cleaning caches…") }
        if isScanning { return (.clean, "Scanning · \(scanProgress.percent)%") }
        if isAnalyzingDisk { return (.disk, "Analyzing disk…") }
        if let tool = runningTool { return (.tools, "Running \(tool.title)…") }
        return nil
    }

    func isSectionBusy(_ section: SidebarSection) -> Bool {
        switch section {
        case .clean: return isScanning || isCleaning
        case .disk: return isAnalyzingDisk
        case .tools: return runningTool != nil
        default: return false
        }
    }

    func openCompletedNotice() {
        guard let notice = completedNotice else { return }
        showOnboarding = false
        selectedSection = notice.section
        completedNotice = nil
    }

    private static let menuBarKey = "HolyMole.showMenuBarIcon"
    private static let menuBarModeKey = "HolyMole.menuBarMode"
    private static let intervalKey = "HolyMole.refreshIntervalSeconds"
    private static let onboardingKey = "HolyMole.onboardingCompleted"

    private let client = MoleClient()
    private var statusTask: Task<Void, Never>?
    private var pollingTask: Task<Void, Never>?
    private var actionTask: Task<Void, Never>?

    init() {
        if UserDefaults.standard.object(forKey: Self.menuBarKey) != nil {
            self.showMenuBarIcon = UserDefaults.standard.bool(forKey: Self.menuBarKey)
        } else {
            self.showMenuBarIcon = true
        }
        let savedInterval = UserDefaults.standard.integer(forKey: Self.intervalKey)
        if let savedMode = UserDefaults.standard.string(forKey: Self.menuBarModeKey),
           let mode = MenuBarMode(rawValue: savedMode)
        {
            self.menuBarMode = mode
        } else {
            self.menuBarMode = .metrics
        }
        self.refreshIntervalSeconds = [10, 30, 60].contains(savedInterval) ? savedInterval : 10
        self.showOnboarding = !UserDefaults.standard.bool(forKey: Self.onboardingKey)

        recheckPermissions()
        refreshStatus()
        refreshHistory()
        restartPolling()
    }

    func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: Self.onboardingKey)
        showOnboarding = false
    }

    func recheckPermissions() {
        hasMoleCLI = ["/opt/homebrew/bin/mo", "/usr/local/bin/mo", "/opt/homebrew/bin/mole", "/usr/local/bin/mole"]
            .contains { FileManager.default.isExecutableFile(atPath: $0) }

        let probes = [
            (NSHomeDirectory() as NSString).appendingPathComponent("Library/Safari"),
            (NSHomeDirectory() as NSString).appendingPathComponent("Library/Mail"),
            "/Library/Application Support/com.apple.TCC/TCC.db",
        ]
        var granted = false
        for path in probes {
            if FileManager.default.isReadableFile(atPath: path) {
                granted = true
                break
            }
            if (try? FileManager.default.contentsOfDirectory(atPath: path)) != nil {
                granted = true
                break
            }
        }
        hasFullDiskAccess = granted
    }

    func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    func refreshStatus() {
        statusTask?.cancel()
        statusTask = Task { [weak self] in
            guard let self else { return }
            self.isRefreshingStatus = true
            defer { self.isRefreshingStatus = false }
            do {
                let snapshot = try await self.client.fetchStatus()
                if !Task.isCancelled {
                    self.status = snapshot
                    self.cpuHistory.append(snapshot.cpu.usage)
                    if self.cpuHistory.count > 24 { self.cpuHistory.removeFirst() }
                    self.memoryHistory.append(snapshot.memory.usedPercent)
                    if self.memoryHistory.count > 24 { self.memoryHistory.removeFirst() }
                    self.errorMessage = nil
                }
            } catch {
                if !Task.isCancelled {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func refreshHistory() {
        Task { [weak self] in
            guard let self else { return }
            if let items = try? await self.client.fetchHistory() {
                self.history = items
            }
        }
    }

    func scanClean() {
        guard !isScanning && !isCleaning else { return }
        confirmClean = false
        cleanOutputLines = []
        errorMessage = nil
        actionTask?.cancel()
        actionTask = Task { [weak self] in
            guard let self else { return }
            self.isScanning = true
            self.scanProgress = ScanProgress()
            defer { self.isScanning = false }
            do {
                let result = try await self.client.scanCleanDryRun { [weak self] prog in
                    Task { @MainActor [weak self] in
                        self?.scanProgress = prog
                    }
                }
                if !Task.isCancelled {
                    self.scanResult = result
                    if let first = result.categories.first {
                        self.expandedCategoryIDs = [first.id]
                    }
                    self.completedNotice = ActivityNotice(
                        section: .clean,
                        title: "Scan complete",
                        detail: "\(result.formattedTotal) · click to inspect"
                    )
                }
            } catch {
                if !Task.isCancelled {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func executeClean() {
        guard !isCleaning else { return }
        confirmClean = false
        errorMessage = nil
        actionTask?.cancel()
        actionTask = Task { [weak self] in
            guard let self else { return }
            self.isCleaning = true
            defer { self.isCleaning = false }
            do {
                let lines = try await self.client.runClean()
                if !Task.isCancelled {
                    self.cleanOutputLines = lines
                    self.scanResult = nil
                    self.expandedCategoryIDs = []
                    self.completedNotice = ActivityNotice(
                        section: .clean,
                        title: "Cleanup done",
                        detail: "Click to view log"
                    )
                    self.refreshStatus()
                    self.refreshHistory()
                }
            } catch {
                if !Task.isCancelled {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func toggleCategory(_ id: String) {
        if expandedCategoryIDs.contains(id) {
            expandedCategoryIDs.remove(id)
        } else {
            expandedCategoryIDs.insert(id)
        }
    }

    func analyzeDisk(path: String? = nil) {
        guard !isAnalyzingDisk else { return }
        errorMessage = nil
        Task { [weak self] in
            guard let self else { return }
            self.isAnalyzingDisk = true
            defer { self.isAnalyzingDisk = false }
            do {
                let result = try await self.client.analyzeDisk(path: path)
                self.diskAnalysis = result
                self.completedNotice = ActivityNotice(
                    section: .disk,
                    title: "Disk Map ready",
                    detail: "\(ByteFormat.compact(result.totalBytes)) · click to open"
                )
            } catch {
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func runTool(_ tool: MaintenanceTool, dryRun: Bool) {
        guard runningTool == nil && !isCleaning else { return }
        errorMessage = nil
        Task { [weak self] in
            guard let self else { return }
            self.runningTool = tool
            defer { self.runningTool = nil }
            do {
                let lines = try await self.client.runTool(tool, dryRun: dryRun)
                self.toolOutputs[tool] = lines
                self.completedNotice = ActivityNotice(
                    section: .tools,
                    title: "\(tool.title) \(dryRun ? "preview" : "done")",
                    detail: "Click to inspect"
                )
                if !dryRun {
                    self.refreshStatus()
                    self.refreshHistory()
                }
            } catch {
                self.errorMessage = error.localizedDescription
            }
        }
    }

    private func restartPolling() {
        pollingTask?.cancel()
        let interval = max(5, refreshIntervalSeconds)
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(interval))
                if Task.isCancelled { break }
                self?.refreshStatus()
            }
        }
    }
}
