import AppKit
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @Bindable var store: HolyMoleStore
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Settings")
                        .font(Theme.mono(16, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Text("HolyMole v0.1")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg3)
                }

                sectionGroup {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Menu bar icon")
                                .font(Theme.mono(12, weight: .medium))
                                .foregroundStyle(Theme.fg)
                            Text("Show HolyMole quick-open icon in the macOS menu bar")
                                .font(Theme.mono(10.5))
                                .foregroundStyle(Theme.fg3)
                        }
                        Spacer()
                        Toggle("", isOn: $store.showMenuBarIcon)
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .tint(Theme.fg2)
                    }
                    .padding(14)


                    if store.showMenuBarIcon {
                        hairline

                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Menu bar display")
                                    .font(Theme.mono(12, weight: .medium))
                                    .foregroundStyle(Theme.fg)
                                Text("Show icon only or live CPU / RAM / Disk %")
                                    .font(Theme.mono(10.5))
                                    .foregroundStyle(Theme.fg3)
                            }
                            Spacer()
                            HStack(spacing: 2) {
                                ForEach(MenuBarMode.allCases, id: \.self) { mode in
                                    let isSelected = store.menuBarMode == mode
                                    Button {
                                        store.menuBarMode = mode
                                    } label: {
                                        Text(mode.rawValue)
                                            .font(Theme.mono(11, weight: isSelected ? .medium : .regular))
                                            .foregroundStyle(isSelected ? Theme.fg : Theme.fg3)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(
                                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                    .fill(isSelected ? Theme.elevated : Color.clear)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(2)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.bg))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Theme.line, lineWidth: 1))
                        }
                        .padding(14)
                    }
                    hairline

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Health refresh")
                                .font(Theme.mono(12, weight: .medium))
                                .foregroundStyle(Theme.fg)
                            Text("Polling interval for mo status telemetry")
                                .font(Theme.mono(10.5))
                                .foregroundStyle(Theme.fg3)
                        }
                        Spacer()
                        HStack(spacing: 2) {
                            ForEach([10, 30, 60], id: \.self) { secs in
                                let isSelected = store.refreshIntervalSeconds == secs
                                Button {
                                    store.refreshIntervalSeconds = secs
                                } label: {
                                    Text("\(secs)s")
                                        .font(Theme.mono(11, weight: isSelected ? .medium : .regular))
                                        .foregroundStyle(isSelected ? Theme.fg : Theme.fg3)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(
                                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                .fill(isSelected ? Theme.elevated : Color.clear)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(2)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.bg))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Theme.line, lineWidth: 1))
                    }
                    .padding(14)

                    hairline

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Launch at login")
                                .font(Theme.mono(12, weight: .medium))
                                .foregroundStyle(Theme.fg)
                            Text("Start HolyMole automatically when you sign in")
                                .font(Theme.mono(10.5))
                                .foregroundStyle(Theme.fg3)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { launchAtLogin },
                            set: { toggleLaunchAtLogin($0) }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .tint(Theme.fg2)
                    }
                    .padding(14)
                }

                sectionGroup {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Permissions")
                                .font(Theme.mono(12, weight: .medium))
                                .foregroundStyle(Theme.fg)
                            Text(store.hasFullDiskAccess ? "Full Disk Access granted" : "Full Disk Access not granted")
                                .font(Theme.mono(10.5))
                                .foregroundStyle(store.hasFullDiskAccess ? Color(hex: 0x34D399) : Theme.warn)
                        }
                        Spacer()
                        PrimaryButton(title: "Review Setup", accent: false) {
                            store.recheckPermissions()
                            store.showOnboarding = true
                        }
                    }
                    .padding(14)

                    hairline

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Powered by Mole")
                                .font(Theme.mono(12, weight: .medium))
                                .foregroundStyle(Theme.fg)
                            Text("github.com/tw93/Mole · open-source macOS cleaner CLI")
                                .font(Theme.mono(10.5))
                                .foregroundStyle(Theme.fg3)
                        }
                        Spacer()
                        if let url = URL(string: "https://github.com/tw93/Mole") {
                            Link("Open ↗", destination: url)
                                .font(Theme.mono(11, weight: .medium))
                                .foregroundStyle(Theme.fg2)
                        }
                    }
                    .padding(14)
                }
            }
            .padding(20)
        }
    }

    private var hairline: some View {
        Rectangle().fill(Theme.line).frame(height: 1)
    }

    private func sectionGroup<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.panel.opacity(0.9)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }

    private func toggleLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
