import SwiftUI

private enum InspectedMetric: String, CaseIterable {
    case cpu = "CPU"
    case memory = "Memory"
    case disk = "Disk"
}

struct HealthView: View {
    let store: HolyMoleStore
    @State private var inspected: InspectedMetric = .cpu

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                if let s = store.status {
                    heroCard(s)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        if let disk = s.primaryDisk {
                            MetricCard(
                                icon: "internaldrive",
                                assetName: "kpi-disk",
                                title: "Disk",
                                headline: "\(Int(disk.usedPercent.rounded()))%",
                                subline: "\(ByteFormat.compact(disk.freeBytes)) free of \(ByteFormat.compact(disk.total))",
                                percent: disk.usedPercent,
                                isWarn: disk.usedPercent >= 85,
                                isSelected: inspected == .disk,
                                footer: disk.smartStatus.map { "SMART: \($0)" },
                                sparkline: []
                            ) {
                                inspected = .disk
                            }
                        }

                        MetricCard(
                            icon: "memorychip",
                            assetName: "kpi-memory",
                            title: "Memory",
                            headline: "\(Int(s.memory.usedPercent.rounded()))%",
                            subline: "\(ByteFormat.gib(s.memory.used)) / \(ByteFormat.gib(s.memory.total))",
                            percent: s.memory.usedPercent,
                            isWarn: s.memory.usedPercent >= 85,
                            isSelected: inspected == .memory,
                            footer: memoryFooter(s.memory),
                            sparkline: store.memoryHistory
                        ) {
                            inspected = .memory
                        }

                        MetricCard(
                            icon: "cpu",
                            assetName: "kpi-cpu",
                            title: "CPU",
                            headline: "\(Int(s.cpu.usage.rounded()))%",
                            subline: s.cpu.logicalCPU.map { "\($0) logical cores" } ?? "Apple Silicon",
                            percent: s.cpu.usage,
                            isWarn: s.cpu.usage >= 85,
                            isSelected: inspected == .cpu,
                            footer: s.thermal?.systemPower.map { String(format: "Power: %.1f W", $0) },
                            sparkline: store.cpuHistory
                        ) {
                            inspected = .cpu
                        }

                        if let bat = s.primaryBattery {
                            MetricCard(
                                icon: "battery.100percent",
                                assetName: "kpi-battery",
                                title: "Battery",
                                headline: "\(Int(bat.percent.rounded()))%",
                                subline: [bat.status, bat.health].compactMap { $0 }.joined(separator: " · "),
                                percent: bat.percent,
                                isWarn: bat.percent <= 20,
                                isSelected: false,
                                footer: batteryFooter(bat, thermal: s.thermal),
                                sparkline: []
                            ) {}
                        }
                    }

                    consumersPanel(s)
                } else if let error = store.errorMessage {
                    VStack(spacing: 12) {
                        HolyMoleHeroMascot(isActive: false)
                        Text(error)
                            .font(Theme.mono(12))
                            .foregroundStyle(Theme.warn)
                            .multilineTextAlignment(.center)
                        PrimaryButton(title: "Retry", accent: true) {
                            store.refreshStatus()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 80)
                } else {
                    HealthLoadingView()
                }
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                        .foregroundStyle(diskHigh ? Theme.warn : Theme.fg2)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            Capsule().fill(diskHigh ? Theme.warn.opacity(0.12) : Color.white.opacity(0.06))
                        )
                }
                if let disk = s.primaryDisk {
                    Text("\(ByteFormat.compact(disk.freeBytes)) available · memory \(s.memory.pressure ?? "normal")")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg2)
                }
            }

            Spacer()

            PrimaryButton(title: "Smart Clean →", accent: true) {
                store.selectedSection = .clean
                if store.scanResult == nil {
                    store.scanClean()
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Theme.silkCardGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func consumersPanel(_ s: MoleStatusSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Top \(inspected.rawValue) consumers")
                    .font(Theme.mono(11.5, weight: .semibold))
                    .foregroundStyle(Theme.fg)
                Spacer()
                HStack(spacing: 4) {
                    ForEach(InspectedMetric.allCases, id: \.self) { m in
                        Button {
                            withAnimation(.easeInOut(duration: 0.14)) {
                                inspected = m
                            }
                        } label: {
                            Text(m.rawValue)
                                .font(Theme.mono(10, weight: inspected == m ? .semibold : .regular))
                                .foregroundStyle(inspected == m ? Theme.fg : Theme.fg3)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .fill(inspected == m ? Theme.elevated : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            switch inspected {
            case .cpu:
                let procs = (s.topProcesses ?? []).sorted { $0.cpu > $1.cpu }.prefix(6)
                let maxVal = max(1.0, procs.first?.cpu ?? 100.0)
                if procs.isEmpty {
                    Text("No active process telemetry yet.")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg3)
                } else {
                    VStack(spacing: 7) {
                        ForEach(Array(procs)) { proc in
                            ConsumerRow(
                                name: proc.name,
                                ratio: proc.cpu / maxVal,
                                value: String(format: "%.1f%%", proc.cpu),
                                isWarn: proc.cpu >= 80
                            )
                        }
                    }
                }

            case .memory:
                let procs = (s.topProcesses ?? [])
                    .sorted { ($0.memoryBytes ?? 0) > ($1.memoryBytes ?? 0) }
                    .prefix(6)
                let maxBytes = Double(max(1, procs.first?.memoryBytes ?? 1))
                if procs.isEmpty {
                    Text("No active process telemetry yet.")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg3)
                } else {
                    VStack(spacing: 7) {
                        ForEach(Array(procs)) { proc in
                            let bytes = proc.memoryBytes ?? 0
                            ConsumerRow(
                                name: proc.name,
                                ratio: Double(bytes) / maxBytes,
                                value: "\(ByteFormat.compact(bytes)) · \(String(format: "%.1f%%", proc.memory))",
                                isWarn: proc.memory >= 12
                            )
                        }
                    }
                }

            case .disk:
                if let scan = store.scanResult, !scan.categories.isEmpty {
                    let maxBytes = Double(max(1, scan.categories.first?.bytes ?? 1))
                    VStack(spacing: 7) {
                        ForEach(scan.categories.prefix(5)) { cat in
                            ConsumerRow(
                                name: cat.name,
                                ratio: Double(cat.bytes) / maxBytes,
                                value: cat.formattedSize,
                                isWarn: cat.bytes >= 500_000_000
                            )
                        }
                    }
                } else {
                    HStack {
                        Text("Run Disk Map or Smart Clean to inspect top folders and caches.")
                            .font(Theme.mono(11))
                            .foregroundStyle(Theme.fg3)
                        Spacer()
                        PrimaryButton(title: "Open Disk Map →", accent: false) {
                            store.selectedSection = .disk
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.silkCardGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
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

private struct HealthLoadingView: View {
    @State private var pulse = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                HolyMoleHeroMascot(isActive: true)
                    .scaleEffect(0.68)
                    .frame(width: 72, height: 72)

                VStack(alignment: .leading, spacing: 5) {
                    Text("Initializing HolyMole…")
                        .font(Theme.mono(14, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Text("Reading disk, memory, CPU, and process telemetry")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg3)
                }
                Spacer()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.silkCardGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Theme.line, lineWidth: 1)
            )

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(0..<4, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 9) {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                                .frame(width: 30, height: 30)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.white.opacity(0.06))
                                .frame(width: 64, height: 11)
                            Spacer()
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.white.opacity(0.08))
                                .frame(width: 42, height: 16)
                        }

                        Capsule()
                            .fill(Color.white.opacity(0.06))
                            .frame(height: 4)

                        Spacer(minLength: 0)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.05))
                            .frame(width: 120, height: 10)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, minHeight: 152, maxHeight: 152, alignment: .topLeading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Theme.silkCardGradient)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    )
                }
            }
            .opacity(pulse ? 0.55 : 0.92)
            .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: pulse)
            .onAppear { pulse = true }
        }
    }
}

private struct ConsumerRow: View {
    let name: String
    let ratio: Double
    let value: String
    let isWarn: Bool

    var body: some View {
        HStack(spacing: 10) {
            Text(name)
                .font(Theme.mono(11))
                .foregroundStyle(Theme.fg2)
                .lineLimit(1)
            Spacer()
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.track)
                Capsule()
                    .fill(isWarn ? Theme.warn : Theme.ok)
                    .frame(width: 72 * max(0.04, min(1.0, ratio)))
            }
            .frame(width: 72, height: 3)
            Text(value)
                .font(Theme.mono(11, weight: .medium))
                .foregroundStyle(isWarn ? Theme.warn : Theme.fg)
                .frame(minWidth: 96, alignment: .trailing)
        }
    }
}

private struct HealthRing: View {
    let score: Int

    var body: some View {
        let ratio = max(0, min(1, Double(score) / 100.0))
        let color = score < 60 ? Theme.warn : Theme.ok
        ZStack {
            Circle()
                .stroke(Theme.track, lineWidth: 4.5)
            Circle()
                .trim(from: 0, to: ratio)
                .stroke(color, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.4), value: score)
            Text("\(score)")
                .font(Theme.mono(14.5, weight: .semibold))
                .foregroundStyle(Theme.fg)
                .contentTransition(.numericText())
        }
        .frame(width: 52, height: 52)
    }
}

private struct MetricCard: View {
    let icon: String
    let assetName: String?
    let title: String
    let headline: String
    let subline: String
    let percent: Double
    let isWarn: Bool
    let isSelected: Bool
    let footer: String?
    let sparkline: [Double]
    let onTap: () -> Void

    @State private var isHovered = false

    var body: some View {
        let clamped = max(0, min(100, percent))
        let activeColor = isWarn ? Theme.warn : Theme.ok
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 9) {
                    KPIIconBadge(systemName: icon, tint: isWarn ? Theme.warn : Theme.fg2, assetName: assetName, size: 30)
                    Text(title)
                        .font(Theme.mono(12, weight: .medium))
                        .foregroundStyle(Theme.fg2)
                    Spacer()
                    Text(headline)
                        .font(Theme.mono(17, weight: .semibold))
                        .foregroundStyle(isWarn ? Theme.warn : Theme.fg)
                        .contentTransition(.numericText())
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.track)
                        Capsule()
                            .fill(activeColor)
                            .frame(width: max(4, geo.size.width * CGFloat(clamped / 100.0)))
                            .animation(.easeOut(duration: 0.25), value: clamped)
                    }
                }
                .frame(height: 4)

                if sparkline.count >= 2 {
                    SparklineWave(values: sparkline, tint: activeColor)
                        .frame(height: 24)
                } else {
                    Spacer(minLength: 0)
                }

                Spacer(minLength: 0)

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
            .frame(maxWidth: .infinity, minHeight: 152, maxHeight: 152, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.silkCardGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected || isHovered ? Theme.lineHi : Theme.line, lineWidth: 1)
            )
            .animation(.easeOut(duration: 0.14), value: isHovered)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
                    Gradient(colors: [tint.opacity(0.14), tint.opacity(0.0)]),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: 0, y: size.height)
                )
            )
            ctx.stroke(line, with: .color(tint.opacity(0.75)), lineWidth: 1.3)
        }
    }
}
