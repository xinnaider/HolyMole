import SwiftUI

struct MainWindowView: View {
    @Bindable var store: HolyMoleStore
    @Namespace private var sidebarNamespace

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            AmbientBackdropView(accentActive: store.isScanning || store.isCleaning)

            if store.showOnboarding {
                OnboardingView(store: store)
                    .transition(.opacity)
            } else {
                HStack(spacing: 0) {
                    sidebar
                    Rectangle()
                        .fill(Theme.line)
                        .frame(width: 1)
                        .ignoresSafeArea(edges: .top)
                    detailWorkspace
                        .padding(.top, 14)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea(edges: .top)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: store.showOnboarding)
        .frame(minWidth: 780, minHeight: 540)
        .preferredColorScheme(.dark)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                MoleMarkView(size: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text("HolyMole")
                        .font(Theme.mono(13.5, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Text("mo cleaner")
                        .font(Theme.mono(9.5))
                        .foregroundStyle(Theme.fg3)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 40)
            .padding(.bottom, 16)

            VStack(spacing: 3) {
                ForEach(SidebarSection.allCases) { section in
                    SidebarRow(
                        section: section,
                        badge: badge(for: section),
                        isBusy: store.isSectionBusy(section),
                        hasUnreadDone: store.completedNotice?.section == section && store.selectedSection != section,
                        isSelected: store.selectedSection == section,
                        namespace: sidebarNamespace
                    ) {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            store.selectedSection = section
                        }
                    }
                }
            }
            .padding(.horizontal, 8)

            Spacer()

            // Live activity or clickable completion notice in sidebar
            if let task = store.activeTaskSummary {
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        store.selectedSection = task.section
                    }
                } label: {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.mini)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(task.label)
                                .font(Theme.mono(10.5, weight: .medium))
                                .foregroundStyle(Theme.fg)
                                .lineLimit(1)
                            Text("in progress")
                                .font(Theme.mono(9.5))
                                .foregroundStyle(Theme.fg3)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.elevated))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Theme.lineHi, lineWidth: 1))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
                .transition(.opacity)
            } else if let notice = store.completedNotice {
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        store.openCompletedNotice()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.warn)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(notice.title)
                                .font(Theme.mono(10.5, weight: .semibold))
                                .foregroundStyle(Theme.fg)
                                .lineLimit(1)
                            Text(notice.detail)
                                .font(Theme.mono(9.5))
                                .foregroundStyle(Theme.fg2)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Theme.fg3)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.warn.opacity(0.11)))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Theme.warn.opacity(0.35), lineWidth: 1))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
                .transition(.opacity)
            }

            if !store.hasFullDiskAccess {
                Button {
                    store.showOnboarding = true
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "lock.shield")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.warn)
                        Text("Permissions")
                            .font(Theme.mono(10.5, weight: .medium))
                            .foregroundStyle(Theme.fg2)
                        Spacer()
                        Circle()
                            .fill(Theme.warn)
                            .frame(width: 6, height: 6)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.warn.opacity(0.08)))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Theme.warn.opacity(0.28), lineWidth: 1))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
            }

            if let disk = store.status?.primaryDisk {
                VStack(alignment: .leading, spacing: 6) {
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
                    .frame(height: 3)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.silkCardGradient))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Theme.line, lineWidth: 1))
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
            }
        }
        .frame(width: 204)
        .background(Theme.sidebar.opacity(0.95))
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
    let isBusy: Bool
    let hasUnreadDone: Bool
    let isSelected: Bool
    let namespace: Namespace.ID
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

                if isBusy {
                    ProgressView()
                        .controlSize(.mini)
                } else if hasUnreadDone {
                    Circle()
                        .fill(Theme.warn)
                        .frame(width: 6, height: 6)
                } else if let badge {
                    Text(badge)
                        .font(Theme.mono(10))
                        .foregroundStyle(Theme.fg3)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Theme.elevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(Theme.lineHi, lineWidth: 1)
                        )
                        .matchedGeometryEffect(id: "activeSidebarPill", in: namespace)
                } else if isHovered {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.025))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
