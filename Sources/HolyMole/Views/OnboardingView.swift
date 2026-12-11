import AppKit
import SwiftUI

struct OnboardingView: View {
    let store: HolyMoleStore

    @State private var copiedBrew = false
    @State private var isDraggingHover = false

    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            // Main draggable HolyMole mascot — drag directly into System Settings → Full Disk Access
            VStack(spacing: 8) {
                HolyMoleHeroMascot(isActive: !store.hasFullDiskAccess || !store.hasMoleCLI)
                    .scaleEffect(isDraggingHover ? 1.03 : 1.0)
                    .animation(.easeOut(duration: 0.14), value: isDraggingHover)
                    .onHover { isDraggingHover = $0 }
                    .onDrag {
                        let url = URL(fileURLWithPath: Bundle.main.bundlePath)
                        return NSItemProvider(object: url as NSURL)
                    }
                    .help("Drag HolyMole into System Settings → Full Disk Access")

                if !store.hasFullDiskAccess {
                    HStack(spacing: 5) {
                        Image(systemName: "hand.draw")
                            .font(.system(size: 10.5))
                        Text("Drag the mascot above into Full Disk Access")
                            .font(Theme.mono(10.5))
                    }
                    .foregroundStyle(Theme.warn)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Theme.warn.opacity(0.10)))
                }
            }

            VStack(spacing: 5) {
                Text("Welcome to HolyMole")
                    .font(Theme.mono(18, weight: .semibold))
                    .foregroundStyle(Theme.fg)
                Text("Two quick checks so HolyMole can inspect caches safely — nothing is ever deleted without your confirmation.")
                    .font(Theme.mono(11))
                    .foregroundStyle(Theme.fg2)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)
            }

            VStack(spacing: 10) {
                PermissionRow(
                    icon: "terminal",
                    title: "Mole CLI (mo)",
                    subtitle: store.hasMoleCLI
                        ? "Ready at /opt/homebrew/bin/mo"
                        : "Install via Homebrew: brew install mole",
                    granted: store.hasMoleCLI
                ) {
                    if !store.hasMoleCLI {
                        PrimaryButton(title: copiedBrew ? "Copied" : "Copy command", accent: false) {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString("brew install mole", forType: .string)
                            copiedBrew = true
                        }
                    }
                }

                PermissionRow(
                    icon: "lock.shield",
                    title: "Full Disk Access",
                    subtitle: store.hasFullDiskAccess
                        ? "Granted — full cache & app leftovers visibility"
                        : "Click Open Settings, then drag the HolyMole mascot into the list",
                    granted: store.hasFullDiskAccess
                ) {
                    if !store.hasFullDiskAccess {
                        PrimaryButton(title: "Open Settings ↗", accent: true) {
                            store.openFullDiskAccessSettings()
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
                    title: store.hasFullDiskAccess && store.hasMoleCLI ? "Start HolyMole →" : "Continue →",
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
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            store.recheckPermissions()
        }
    }
}

private struct PermissionRow<Action: View>: View {
    let icon: String
    let title: String
    let subtitle: String
    let granted: Bool
    @ViewBuilder let action: () -> Action

    var body: some View {
        HStack(spacing: 12) {
            KPIIconBadge(systemName: icon, tint: granted ? Theme.fg : Theme.warn, size: 32)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(Theme.mono(12.5, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Image(systemName: granted ? "checkmark.circle.fill" : "exclamationmark.circle")
                        .font(.system(size: 11))
                        .foregroundStyle(granted ? Theme.ok : Theme.warn)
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
                .fill(Theme.silkCardGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(granted ? Theme.lineHi : Theme.line, lineWidth: 1)
        )
    }
}
