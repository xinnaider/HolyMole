import AppKit
import SwiftUI

struct OnboardingView: View {
    let store: HolyMoleStore

    @State private var copiedBrew = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()

            HolyMoleHeroMascot(isActive: !store.hasFullDiskAccess || !store.hasMoleCLI)

            VStack(spacing: 5) {
                Text("Welcome to HolyMole")
                    .font(Theme.mono(18, weight: .semibold))
                    .foregroundStyle(Theme.fg)
                Text("Grant macOS permissions so Mole can inspect caches and disk usage safely.")
                    .font(Theme.mono(11.5))
                    .foregroundStyle(Theme.fg2)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 440)
            }

            VStack(spacing: 10) {
                PermissionRow(
                    icon: "terminal.fill",
                    tint: Color(hex: 0x38BDF8),
                    title: "Mole CLI (mo)",
                    subtitle: store.hasMoleCLI
                        ? "Detected at /opt/homebrew/bin/mo"
                        : "Required engine · install via brew install mole",
                    granted: store.hasMoleCLI
                ) {
                    if !store.hasMoleCLI {
                        PrimaryButton(title: copiedBrew ? "Copied" : "Copy brew", accent: false) {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString("brew install mole", forType: .string)
                            copiedBrew = true
                        }
                    }
                }

                PermissionRow(
                    icon: "lock.shield.fill",
                    tint: Theme.warn,
                    title: "Full Disk Access",
                    subtitle: store.hasFullDiskAccess
                        ? "Granted — full cache & app leftovers visibility"
                        : "Drag HolyMole into System Settings → Full Disk Access",
                    granted: store.hasFullDiskAccess
                ) {
                    if !store.hasFullDiskAccess {
                        HStack(spacing: 8) {
                            DraggableAppIcon()
                            PrimaryButton(title: "Open Settings ↗", accent: true) {
                                store.openFullDiskAccessSettings()
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: 540)

            HStack(spacing: 10) {
                PrimaryButton(title: "Recheck", accent: false) {
                    store.recheckPermissions()
                }
                PrimaryButton(
                    title: store.hasFullDiskAccess && store.hasMoleCLI ? "Start HolyMole →" : "Continue anyway →",
                    accent: store.hasFullDiskAccess && store.hasMoleCLI
                ) {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        store.completeOnboarding()
                    }
                }
            }
            .padding(.top, 4)

            Spacer()
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct DraggableAppIcon: View {
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 6) {
            MoleMarkView(size: 18)
            Text("Drag app")
                .font(Theme.mono(10.5, weight: .medium))
                .foregroundStyle(Theme.fg)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isHovered ? Theme.elevated : Theme.bg)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isHovered ? Theme.warn.opacity(0.6) : Theme.lineHi, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
        )
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .onHover { isHovered = $0 }
        .onDrag {
            let url = URL(fileURLWithPath: Bundle.main.bundlePath)
            return NSItemProvider(object: url as NSURL)
        }
        .help("Drag HolyMole.app into System Settings → Full Disk Access")
    }
}

private struct PermissionRow<Action: View>: View {
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String
    let granted: Bool
    @ViewBuilder let action: () -> Action

    var body: some View {
        HStack(spacing: 12) {
            KPIIconBadge(systemName: icon, tint: granted ? Color(hex: 0x34D399) : tint, size: 32)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(Theme.mono(12.5, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Image(systemName: granted ? "checkmark.circle.fill" : "exclamationmark.circle")
                        .font(.system(size: 11))
                        .foregroundStyle(granted ? Color(hex: 0x34D399) : Theme.warn)
                }
                Text(subtitle)
                    .font(Theme.mono(10.5))
                    .foregroundStyle(Theme.fg3)
                    .lineLimit(2)
            }

            Spacer()

            action()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.panel.opacity(0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(granted ? Color(hex: 0x34D399).opacity(0.28) : Theme.line, lineWidth: 1)
        )
    }
}
