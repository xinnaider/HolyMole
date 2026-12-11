import SwiftUI

struct MainWindowView: View {
    @Bindable var store: HolyMoleStore

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle()
                .fill(Theme.line)
                .frame(width: 1)
            detailWorkspace
        }
        .frame(minWidth: 760, minHeight: 520)
        .background(Theme.bg)
        .preferredColorScheme(.dark)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            // App header (space below macOS traffic lights)
            HStack(spacing: 9) {
                MoleMarkView(size: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text("HolyMole")
                        .font(Theme.mono(13, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Text("mo cleaner")
                        .font(Theme.mono(9.5))
                        .foregroundStyle(Theme.fg3)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 16)

            VStack(spacing: 3) {
                ForEach(SidebarSection.allCases) { section in
                    SidebarRow(
                        section: section,
                        badge: badge(for: section),
                        isSelected: store.selectedSection == section
                    ) {
                        store.selectedSection = section
                    }
                }
            }
            .padding(.horizontal, 8)

            Spacer()

            // Quiet disk summary pill at bottom of sidebar
            if let disk = store.status?.primaryDisk {
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("Disk free")
                            .font(Theme.mono(10))
                            .foregroundStyle(Theme.fg3)
                        Spacer()
                        Text(ByteFormat.compact(disk.freeBytes))
                            .font(Theme.mono(10.5, weight: .medium))
                            .foregroundStyle(disk.usedPercent >= 85 ? Theme.warn : Theme.fg2)
                    }
                    GeometryReader { geo in
                        let ratio = max(0, min(1, disk.usedPercent / 100.0))
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.track)
                            Capsule()
                                .fill(disk.usedPercent >= 85 ? Theme.warn : Theme.ok)
                                .frame(width: geo.size.width * ratio)
                        }
                    }
                    .frame(height: 2.5)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.panel))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Theme.line, lineWidth: 1))
                .padding(10)
            }
        }
        .frame(width: 196)
        .background(Theme.sidebar)
    }

    @ViewBuilder
    private var detailWorkspace: some View {
        switch store.selectedSection {
        case .health:
            HealthView(store: store)
        case .clean:
            SmartCleanView(store: store)
        case .disk:
            DiskMapView(store: store)
        case .tools:
            ToolsView(store: store)
        case .history:
            HistoryView(store: store)
        case .settings:
            SettingsView(store: store)
        }
    }

    private func badge(for section: SidebarSection) -> String? {
        switch section {
        case .health:
            return store.status.map { "\($0.healthScore)" }
        case .clean:
            return store.scanResult?.formattedTotal
        default:
            return nil
        }
    }
}

private struct SidebarRow: View {
    let section: SidebarSection
    let badge: String?
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: section.symbol)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(isSelected ? Theme.fg : Theme.fg3)
                    .frame(width: 16)

                Text(section.rawValue)
                    .font(Theme.mono(12, weight: isSelected ? .medium : .regular))
                    .foregroundStyle(isSelected ? Theme.fg : Theme.fg2)

                Spacer()

                if let badge {
                    Text(badge)
                        .font(Theme.mono(10))
                        .foregroundStyle(Theme.fg3)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? Theme.elevated : (isHovered ? Color.white.opacity(0.025) : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? Theme.line : Color.clear, lineWidth: 1)
            )
            .animation(.easeOut(duration: 0.12), value: isSelected)
            .animation(.easeOut(duration: 0.10), value: isHovered)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
