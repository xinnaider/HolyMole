import AppKit
import Observation
import SwiftUI

@main
struct HolyMoleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store = HolyMoleStore()

    var body: some Scene {
        Window("HolyMole", id: "main") {
            MainWindowView(store: store)
                .onAppear {
                    appDelegate.attach(store: store)
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 820, height: 560)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private weak var store: HolyMoleStore?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
        return true
    }

    func attach(store: HolyMoleStore) {
        guard self.store == nil else { return }
        self.store = store
        syncMenuBarItem()
        observeMenuBarPref()
    }
    private func observeMenuBarPref() {
        guard let store else { return }
        withObservationTracking {
            _ = store.showMenuBarIcon
            _ = store.menuBarMode
            _ = store.status
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.syncMenuBarItem()
                self?.observeMenuBarPref()
            }
        }
    }

    private func syncMenuBarItem() {
        guard let store else { return }
        if store.showMenuBarIcon {
            if statusItem == nil {
                let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
                item.button?.target = self
                item.button?.action = #selector(bringWindowToFront)
                statusItem = item
            }
            statusItem?.button?.image = HolyMoleMenuBarIcon.render(
                status: store.status,
                mode: store.menuBarMode
            )
        } else if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
    }

    @objc private func bringWindowToFront() {
        NSApp.activate(ignoringOtherApps: true)
        if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
            window.makeKeyAndOrderFront(nil)
        }
    }
}
