import SwiftUI

struct HealthView: View {
    let store: HolyMoleStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let s = store.status {
                    heroCard(s)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        if let disk = s.primaryDisk {
                            MetricCard(
                                icon: "internaldrive.fill",
                                tint: disk.usedPercent >= 85 ? Theme.warn : Color(hex: 0x38BDF8),
                                title: "Disk",
                                headline: "\(Int(disk.usedPercent.rounded()))%",
                                subline: "\(ByteFormat.compact(disk.freeBytes)) free of \(ByteFormat.compact(disk.total))",
                                percent: disk.usedPercent,
                                isWarn: disk.usedPercent >= 85,
                                footer: disk.smartStatus.map { "SMART: \($0)" },
                                sparkline: []
                            )
                        }

                        MetricCard(
                            icon: "memorychip.fill",
                            tint: Color(hex: 0x9B7BFF),
                            title: "Memory",
                            headline: "\(Int(s.memory.usedPercent.rounded()))%",
                            subline: "\(ByteFormat.gib(s.memory.used)) / \(ByteFormat.gib(s.memory.total))",
                            percent: s.memory.usedPercent,
                            isWarn: s.memory.usedPercent >= 85,
                            footer: memoryFooter(s.memory),
                            sparkline: store.memoryHistory
                        )

                        MetricCard(
                            icon: "cpu.fill",
                            tint: Color(hex: 0x38BDF8),
                            title: "CPU",
                            headline: "\(Int(s.cpu.usage.rounded()))%",
                            subline: s.cpu.logicalCPU.map { "\($0) logical cores" } ?? "Apple Silicon",
                            percent: s.cpu.usage,
                            isWarn: s.cpu.usage >= 85,
                            footer: s.thermal?.systemPower.map { String(format: "Power: %.1f W", $0) },
                            sparkline: store.cpuHistory
                        )

                        if let bat = s.primaryBattery {
                            MetricCard(
                                icon: "bolt.batteryblock.fill",
                                tint: Color(hex: 0x34D399),
                                title: "Battery",
                                headline: "\(Int(bat.percent.rounded()))%",
                                subline: [bat.status, bat.health].compactMap { $0 }.joined(separator: " · "),
                                percent: bat.percent,
                                isWarn: bat.percent <= 20,
                                footer: batteryFooter(bat, thermal: s.thermal),
                                sparkline: []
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

    private func heroCard(_ s: MoleStatusSnapshot) -> some View {
        let diskHigh = (s.primaryDisk?.usedPercent ?? 0) >= 85
        return HStack(spacing: 16) {
            HealthRing(score: s.healthScore)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("System Health")
                        .font(Theme.mono(15, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Text(diskHigh ? "Disk Tight" : "Healthy")
                        .font(Theme.mono(10, weight: .medium))
                        .foregroundStyle(diskHigh ? Theme.warn : Color(hex: 0x34D399))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            Capsule().fill((diskHigh ? Theme.warn : Color(hex: 0x34D399)).opacity(0.14))
                        )
                }
                if let disk = s.primaryDisk {
                    Text("\(ByteFormat.compact(disk.freeBytes)) available · memory \(s.memory.pressure ?? "normal")")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg2)
                }
            }

            Spacer()

            PrimaryButton(title: "Smart Clean →", accent: diskHigh) {
                store.selectedSection = .clean
                if store.scanResult == nil {
                    store.scanClean()
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Theme.panel.opacity(0.88))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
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

private struct HealthRing: View {
    let score: Int

    var body: some View {
        let ratio = max(0, min(1, Double(score) / 100.0))
        let color = score < 60 ? Theme.warn : Color(hex: 0x34D399)
        ZStack {
            Circle()
                .stroke(Theme.track, lineWidth: 5)
            Circle()
                .trim(from: 0, to: ratio)
                .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.45), radius: 5)
                .animation(.easeOut(duration: 0.45), value: score)
            Text("\(score)")
                .font(Theme.mono(15, weight: .semibold))
                .foregroundStyle(Theme.fg)
                .contentTransition(.numericText())
        }
        .frame(width: 52, height: 52)
    }
}

private struct MetricCard: View {
    let icon: String
    let tint: Color
    let title: String
    let headline: String
    let subline: String
    let percent: Double
    let isWarn: Bool
    let footer: String?
    let sparkline: [Double]

    @State private var isHovered = false
    private let segments = 16

    var body: some View {
        let lit = Int((max(0, min(100, percent)) / 100.0 * Double(segments)).rounded())
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 9) {
                KPIIconBadge(systemName: icon, tint: isWarn ? Theme.warn : tint, size: 28)
                Text(title)
                    .font(Theme.mono(12, weight: .medium))
                    .foregroundStyle(Theme.fg2)
                Spacer()
                Text(headline)
                    .font(Theme.mono(17, weight: .semibold))
                    .foregroundStyle(isWarn ? Theme.warn : Theme.fg)
                    .contentTransition(.numericText())
            }

            HStack(spacing: 3) {
                ForEach(0..<segments, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(i < lit ? (isWarn ? Theme.warn : tint) : Theme.track)
                        .frame(height: 7)
                }
            }
            .animation(.easeOut(duration: 0.22), value: lit)

            if sparkline.count >= 2 {
                SparklineWave(values: sparkline, tint: isWarn ? Theme.warn : tint)
                    .frame(height: 22)
            }

            VStack(alignment: .leading, spacing: 3) {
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
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.panel.opacity(0.88))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isHovered ? Theme.lineHi : Theme.line, lineWidth: 1)
        )
        .animation(.easeOut(duration: 0.14), value: isHovered)
        .onHover { isHovered = $0 }
    }
}

private struct SparklineWave: View {
    let values: [Double]
    let tint: Color

    var body: some View {
        Canvas { ctx, size in
            guard values.count >= 2 else { return }
            let stepX = size.width / CGFloat(values.count - 1)
            var line = Path()
            var fill = Path()

            for (i, val) in values.enumerated() {
                let x = CGFloat(i) * stepX
                let clamped = max(0, min(100, val)) / 100.0
                let y = size.height - (CGFloat(clamped) * (size.height - 4) + 2)
                if i == 0 {
                    line.move(to: CGPoint(x: x, y: y))
                    fill.move(to: CGPoint(x: x, y: size.height))
                    fill.addLine(to: CGPoint(x: x, y: y))
                } else {
                    line.addLine(to: CGPoint(x: x, y: y))
                    fill.addLine(to: CGPoint(x: x, y: y))
                }
            }
            fill.addLine(to: CGPoint(x: size.width, y: size.height))
            fill.closeSubpath()

            ctx.fill(
                fill,
                with: .linearGradient(
                    Gradient(colors: [tint.opacity(0.22), tint.opacity(0.0)]),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: 0, y: size.height)
                )
            )
            ctx.stroke(line, with: .color(tint.opacity(0.85)), lineWidth: 1.4)
        }
    }
}
