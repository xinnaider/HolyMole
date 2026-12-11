import SwiftUI

struct SmartCleanView: View {
    @Bindable var store: HolyMoleStore

    private var filteredCategories: [CleanCategory] {
        guard let scan = store.scanResult else { return [] }
        let q = store.cleanFilter.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return scan.categories }
        return scan.categories.compactMap { cat in
            if cat.name.lowercased().contains(q) { return cat }
            let matchingItems = cat.items.filter {
                $0.name.lowercased().contains(q) || $0.detail.lowercased().contains(q)
            }
            guard !matchingItems.isEmpty else { return nil }
            let total = matchingItems.reduce(0) { $0 + $1.bytes }
            return CleanCategory(id: cat.id, name: cat.name, items: matchingItems, bytes: total)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            headerBar

            if store.confirmClean, let scan = store.scanResult {
                confirmBanner(scan: scan)
            }

            if store.isScanning {
                statusBanner("Scanning safe caches (dry-run)···", accent: false)
            } else if store.isCleaning {
                statusBanner("Cleaning selected caches···", accent: true)
            } else if let scan = store.scanResult {
                scanContent(scan: scan)
            } else if !store.cleanOutputLines.isEmpty {
                cleanupLogView
            } else {
                emptyState
            }

            if let error = store.errorMessage {
                Text(error)
                    .font(Theme.mono(11))
                    .foregroundStyle(Theme.warn)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Smart Clean")
                    .font(Theme.mono(16, weight: .semibold))
                    .foregroundStyle(Theme.fg)
                if let scan = store.scanResult {
                    Text("\(scan.formattedTotal) reclaimable · \(scan.totalEntries) items across \(scan.categories.count) groups")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg2)
                } else {
                    Text("Dry-run preview first — inspect every item before deleting.")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg3)
                }
            }

            Spacer()

            HStack(spacing: 8) {
                PrimaryButton(
                    title: store.scanResult == nil ? "Scan" : "Rescan",
                    accent: false,
                    disabled: store.isScanning || store.isCleaning
                ) {
                    store.scanClean()
                }

                if let scan = store.scanResult, scan.totalBytes > 0 {
                    PrimaryButton(
                        title: "Clean \(scan.formattedTotal)",
                        accent: true,
                        disabled: store.isScanning || store.isCleaning
                    ) {
                        withAnimation(.easeInOut(duration: 0.14)) {
                            store.confirmClean = true
                        }
                    }
                }
            }
        }
    }

    private func confirmBanner(scan: CleanScanResult) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Run `mo clean` now?")
                    .font(Theme.mono(12, weight: .semibold))
                    .foregroundStyle(Theme.fg)
                Text("Removes \(scan.totalEntries) cache entries (\(scan.formattedTotal)) using Mole's safety whitelist.")
                    .font(Theme.mono(10.5))
                    .foregroundStyle(Theme.fg2)
            }
            Spacer()
            PrimaryButton(title: "Cancel", accent: false) {
                withAnimation(.easeInOut(duration: 0.14)) {
                    store.confirmClean = false
                }
            }
            PrimaryButton(title: "Confirm", accent: true) {
                store.executeClean()
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Theme.warn.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Theme.warn.opacity(0.40), lineWidth: 1)
        )
    }

    private func scanContent(scan: CleanScanResult) -> some View {
        let allExpanded = !filteredCategories.isEmpty && filteredCategories.allSatisfy { store.expandedCategoryIDs.contains($0.id) }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.fg3)
                    TextField("Filter caches, browsers, apps…", text: $store.cleanFilter)
                        .textFieldStyle(.plain)
                        .font(Theme.mono(11.5))
                        .foregroundStyle(Theme.fg)
                    if !store.cleanFilter.isEmpty {
                        Button {
                            store.cleanFilter = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.fg3)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Theme.panel.opacity(0.9))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )

                PrimaryButton(title: allExpanded ? "Collapse" : "Expand all", accent: false) {
                    withAnimation(.easeInOut(duration: 0.14)) {
                        if allExpanded {
                            store.expandedCategoryIDs.removeAll()
                        } else {
                            store.expandedCategoryIDs = Set(filteredCategories.map(\.id))
                        }
                    }
                }
            }
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 6) {
                    let maxBytes = max(1, scan.categories.first?.bytes ?? 1)
                    ForEach(filteredCategories) { category in
                        CategoryAccordion(
                            category: category,
                            maxBytes: maxBytes,
                            isExpanded: store.expandedCategoryIDs.contains(category.id),
                            onToggle: {
                                withAnimation(.easeInOut(duration: 0.14)) {
                                    store.toggleCategory(category.id)
                                }
                            }
                        )
                    }
                }
                .padding(.bottom, 8)
            }

            if let note = scan.notes.first {
                Text("Note: \(note)")
                    .font(Theme.mono(10))
                    .foregroundStyle(Theme.fg3)
                    .lineLimit(1)
            }
        }
    }

    private var cleanupLogView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Cleanup output")
                .font(Theme.mono(11, weight: .medium))
                .foregroundStyle(Theme.fg2)
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(store.cleanOutputLines.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(Theme.mono(11))
                            .foregroundStyle(Theme.fg2)
                            .textSelection(.enabled)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
            }
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Theme.panel.opacity(0.9))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Theme.line, lineWidth: 1)
            )
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            HolyMoleHeroMascot(isActive: false)
            Text("Ready to inspect")
                .font(Theme.mono(13.5, weight: .semibold))
                .foregroundStyle(Theme.fg)
            Text("Click Scan to preview every cache, log, and temp item\nbefore anything is removed.")
                .font(Theme.mono(11))
                .foregroundStyle(Theme.fg3)
                .multilineTextAlignment(.center)
            PrimaryButton(title: "Scan Now", accent: true) {
                store.scanClean()
            }
            .padding(.top, 4)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    private func statusBanner(_ text: String, accent: Bool) -> some View {
        ScanningStatusView(text: text, accent: accent, progress: store.isScanning ? store.scanProgress : nil)
    }
}

private struct CategoryAccordion: View {
    let category: CleanCategory
    let maxBytes: UInt64
    let isExpanded: Bool
    let onToggle: () -> Void

    @State private var isHovered = false

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onToggle) {
                HStack(spacing: 10) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(Theme.fg3)
                        .frame(width: 12)

                    let badge = Self.categoryIcon(for: category.name)
                    KPIIconBadge(systemName: badge.0, tint: badge.1, size: 24)

                    Text(category.name)
                        .font(Theme.mono(12, weight: .medium))
                        .foregroundStyle(Theme.fg)

                    Text("\(category.items.count)")
                        .font(Theme.mono(10))
                        .foregroundStyle(Theme.fg3)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(Color.white.opacity(0.05)))

                    Spacer()

                    let ratio = min(1.0, max(0.05, Double(category.bytes) / Double(maxBytes)))
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.track)
                        Capsule()
                            .fill(category.bytes >= 500_000_000 ? Theme.warn : Theme.ok)
                            .frame(width: 72 * ratio)
                    }
                    .frame(width: 72, height: 3)

                    Text(category.formattedSize)
                        .font(Theme.mono(12, weight: .semibold))
                        .foregroundStyle(category.bytes >= 500_000_000 ? Theme.warn : Theme.fg)
                        .frame(width: 74, alignment: .trailing)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(isHovered ? Color.white.opacity(0.025) : Color.clear)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }

            if isExpanded {
                Rectangle()
                    .fill(Theme.line)
                    .frame(height: 1)

                VStack(spacing: 0) {
                    ForEach(Array(category.items.enumerated()), id: \.element.id) { idx, item in
                        HStack(spacing: 10) {
                            Text(item.name)
                                .font(Theme.mono(11))
                                .foregroundStyle(Theme.fg2)
                                .lineLimit(1)
                            Spacer()
                            if !item.detail.isEmpty {
                                Text(item.detail)
                                    .font(Theme.mono(10))
                                    .foregroundStyle(Theme.fg3)
                                    .lineLimit(1)
                            }
                            Text(item.formattedSize)
                                .font(Theme.mono(11, weight: .medium))
                                .foregroundStyle(Theme.fg)
                                .frame(width: 74, alignment: .trailing)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        if idx < category.items.count - 1 {
                            Rectangle()
                                .fill(Theme.line.opacity(0.6))
                                .frame(height: 1)
                                .padding(.leading, 14)
                        }
                    }
                }
                .background(Theme.bg.opacity(0.5))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Theme.panel.opacity(0.9))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private static func categoryIcon(for name: String) -> (String, Color) {
        let lower = name.lowercased()
        if lower.contains("browser") { return ("globe", Theme.fg2) }
        if lower.contains("user") { return ("folder", Theme.fg2) }
        if lower.contains("dev") || lower.contains("xcode") { return ("hammer", Theme.fg2) }
        if lower.contains("log") { return ("doc.text", Theme.fg2) }
        if lower.contains("app") { return ("square.stack.3d.up", Theme.fg2) }
        return ("sparkles", Theme.fg2)
    }
}

struct PrimaryButton: View {
    let title: String
    let accent: Bool
    var disabled: Bool = false
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Theme.mono(11.5, weight: .semibold))
                .foregroundStyle(accent ? Theme.bg : Theme.fg)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(bgColor)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(accent ? Color.clear : Theme.line, lineWidth: 1)
                )
                .opacity(disabled ? 0.45 : 1.0)
                .animation(.easeOut(duration: 0.12), value: isHovered)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .onHover { isHovered = $0 }
    }

    private var bgColor: Color {
        if accent {
            return isHovered ? Color.white : Theme.fg
        }
        return isHovered ? Theme.elevated : Theme.panel
    }
}

private struct ScanningStatusView: View {
    let text: String
    let accent: Bool
    let progress: ScanProgress?
    @State private var startedAt = Date()

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let elapsed = max(0, Int(context.date.timeIntervalSince(startedAt)))
            VStack(spacing: 12) {
                Spacer()
                HolyMoleHeroMascot(isActive: true)

                Text(text)
                    .font(Theme.mono(13, weight: .semibold))
                    .foregroundStyle(accent ? Theme.warn : Theme.fg)

                if let p = progress {
                    VStack(spacing: 8) {
                        HStack {
                            Text(p.currentCategory)
                                .font(Theme.mono(11, weight: .medium))
                                .foregroundStyle(Theme.fg2)
                                .lineLimit(1)
                            Spacer()
                            Text("\(p.percent)%")
                                .font(Theme.mono(11.5, weight: .semibold))
                                .foregroundStyle(Theme.fg)
                                .contentTransition(.numericText())
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.track)
                                Capsule()
                                    .fill(Theme.ok)
                                    .frame(width: max(6, geo.size.width * p.fraction))
                                    .animation(.easeOut(duration: 0.25), value: p.fraction)
                            }
                        }
                        .frame(height: 4)

                        HStack {
                            Text(p.currentItem.isEmpty ? "Inspecting caches…" : p.currentItem)
                                .font(Theme.mono(10))
                                .foregroundStyle(Theme.fg3)
                                .lineLimit(1)
                            Spacer()
                            if p.bytesFound > 0 {
                                Text("\(ByteFormat.compact(p.bytesFound)) found · \(elapsed)s")
                                    .font(Theme.mono(10))
                                    .foregroundStyle(Theme.warn)
                            } else {
                                Text("\(elapsed)s")
                                    .font(Theme.mono(10))
                                    .foregroundStyle(Theme.fg3)
                            }
                        }
                    }
                    .frame(maxWidth: 360)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.silkCardGradient))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.line, lineWidth: 1))
                } else {
                    Text("Elapsed \(elapsed)s · you can switch tabs while it runs")
                        .font(Theme.mono(10.5))
                        .foregroundStyle(Theme.fg3)
                }

                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
