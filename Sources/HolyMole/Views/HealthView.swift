import SwiftUI

struct HealthView: View {
    let store: HolyMoleStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("System Health")
                            .font(Theme.mono(16, weight: .semibold))
                            .foregroundStyle(Theme.fg)
                        Text("Live telemetry from mo status")
                            .font(Theme.mono(11))
                            .foregroundStyle(Theme.fg3)
                    }
                    Spacer()
                    if let s = store.status {
                        HStack(spacing: 6) {
                            Text("Score")
                                .font(Theme.mono(11))
                                .foregroundStyle(Theme.fg3)
                            Text("\(s.healthScore)/100")
                                .font(Theme.mono(15, weight: .semibold))
                                .foregroundStyle(s.healthScore < 60 ? Theme.warn : Theme.fg)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.panel))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Theme.line, lineWidth: 1))
                    }
                }

                if let s = store.status {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        if let disk = s.primaryDisk {
                            MetricCard(
                                title: "Disk",
                                headline: "\(Int(disk.usedPercent.rounded()))%",
                                subline: "\(ByteFormat.compact(disk.freeBytes)) free of \(ByteFormat.compact(disk.total))",
                                percent: disk.usedPercent,
                                isWarn: disk.usedPercent >= 85,
                                footer: disk.smartStatus.map { "SMART: \($0)" }
                            )
                        }

                        MetricCard(
                            title: "Memory",
                            headline: "\(Int(s.memory.usedPercent.rounded()))%",
                            subline: "\(ByteFormat.gib(s.memory.used)) / \(ByteFormat.gib(s.memory.total))",
                            percent: s.memory.usedPercent,
                            isWarn: s.memory.usedPercent >= 85,
                            footer: memoryFooter(s.memory)
                        )

                        MetricCard(
                            title: "CPU",
                            headline: "\(Int(s.cpu.usage.rounded()))%",
                            subline: s.cpu.logicalCPU.map { "\($0) logical cores" } ?? "Apple Silicon",
                            percent: s.cpu.usage,
                            isWarn: s.cpu.usage >= 85,
                            footer: s.thermal?.systemPower.map { String(format: "Power: %.1f W", $0) }
                        )

                        if let bat = s.primaryBattery {
                            MetricCard(
                                title: "Battery",
                                headline: "\(Int(bat.percent.rounded()))%",
                                subline: [bat.status, bat.health].compactMap { $0 }.joined(separator: " · "),
                                percent: bat.percent,
                                isWarn: bat.percent <= 20,
                                footer: batteryFooter(bat, thermal: s.thermal)
                            )
                        }
                    }
                } else {
                    Text(store.errorMessage ?? "Loading telemetry···")
                        .font(Theme.mono(12))
                        .foregroundStyle(store.errorMessage != nil ? Theme.warn : Theme.fg3)
                        .padding(.top, 24)
                }
            }
            .padding(20)
        }
    }

    private func memoryFooter(_ m: MoleMemory) -> String? {
        var parts: [String] = []
        if let p = m.pressure { parts.append("pressure: \(p)") }
        if let swap = m.swapUsed, swap > 0 { parts.append("swap: \(ByteFormat.gib(swap))") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func batteryFooter(_ b: MoleBattery, thermal: MoleThermal?) -> String? {
        var parts: [String] = []
        if let c = b.cycleCount { parts.append("\(c) cycles") }
        if let t = thermal?.batteryTemp, t > 0 { parts.append(String(format: "%.1f°C", t)) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

private struct MetricCard: View {
    let title: String
    let headline: String
    let subline: String
    let percent: Double
    let isWarn: Bool
    let footer: String?

    private let segments = 16

    var body: some View {
        let lit = Int((max(0, min(100, percent)) / 100.0 * Double(segments)).rounded())
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(Theme.mono(11.5, weight: .medium))
                    .foregroundStyle(Theme.fg2)
                Spacer()
                Text(headline)
                    .font(Theme.mono(16, weight: .semibold))
                    .foregroundStyle(isWarn ? Theme.warn : Theme.fg)
            }

            HStack(spacing: 3) {
                ForEach(0..<segments, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(i < lit ? (isWarn ? Theme.warn : Theme.ok) : Theme.track)
                        .frame(height: 8)
                }
            }

            Text(subline)
                .font(Theme.mono(11))
                .foregroundStyle(Theme.fg2)
                .lineLimit(1)

            if let footer {
                Text(footer)
                    .font(Theme.mono(10))
                    .foregroundStyle(Theme.fg3)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.panel)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }
}
